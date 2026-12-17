#include "InsuranceGameMode.h"
#include "SceneGeometry.h"
#include "SceneHUD.h"
#include "SceneLights.h"
#include "SceneReader.h"
#include "SimulationLink.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Camera/PlayerCameraManager.h"
#include "Engine/GameViewportClient.h"
#include "Engine/LocalPlayer.h"
#include "Engine/World.h"
#include "InputKeyEventArgs.h"
#include "SceneView.h"
#include "UnrealClient.h"
#include "RenderUtils.h"
#include "RHIStats.h"
#include "DynamicRHI.h"
#include "DataDrivenShaderPlatformInfo.h"
#include "HAL/PlatformProcess.h"
#include "Misc/Paths.h"
#include "HAL/IConsoleManager.h"
#include "Framework/Application/SlateApplication.h"
#include "Widgets/SLeafWidget.h"
#include "Widgets/SViewport.h"
#include "Widgets/SWindow.h"
#if PLATFORM_MAC
#include "Mac/MacApplication.h"
#elif PLATFORM_WINDOWS
#include "Windows/WindowsHWrapper.h"
#endif

namespace
{
// The simulation sends a vertical angle. Unreal stores a horizontal angle
// at the camera's reference aspect, then maps it onto the live viewport.
constexpr float ReferenceAspect = 16.f / 9.f;

// Only change project defaults while the packaged game owns the viewport.
// Preserve settings from device profiles and higher priority console overrides.
template<typename T>
struct TLightingOverride
{
    IConsoleVariable* Var;
    T Initial;
    T Current() const
    {
        if constexpr (std::is_same_v<T, float>) return Var->GetFloat();
        else return Var->GetInt();
    }
    explicit TLightingOverride(const TCHAR* Name)
        : Var(IConsoleManager::Get().FindConsoleVariable(Name)), Initial(Var ? Current() : T{}) {}
    void Apply(bool Override, T Value)
    {
        const T Target = Override ? Value : Initial;
        if (Var && Current() != Target && (Var->GetFlags() & ECVF_SetByMask) <= ECVF_SetByCode)
            Var->Set(Target, ECVF_SetByCode);
    }
};
using FLightingOverride = TLightingOverride<int32>;

bool LightingEnabled(const IConsoleVariable* Var)
{
    return Var && Var->GetBool();
}

// Keep aiming responsive between world packets. The renderer owns only the
// unconfirmed angular offset. Position, collisions and the final pose always
// come from the simulation. Sequence numbers distinguish a fresh packet with
// an old camera from one that has actually consumed the latest mouse input.
struct FLocalView
{
    struct FSample { uint32 Id; FVector2D Delta; };
    TArray<FSample, TInlineAllocator<16>> Pending;
    FTransform Pose = FTransform::Identity;
    uint32 Sequence = 0;
    float Pitch = 0.f, Gain = 0.f;

    bool Feedback(FSceneReader& Reader)
    {
        const uint32 Confirmed = Reader.U32();
        Pitch = Reader.F32();
        Gain = Reader.F32();
        if (!Reader.Good() || FMath::Abs(Pitch) > UE_PI || Gain < 0.f || Gain > 1.f) return false;
        Pending.RemoveAll([Confirmed](const FSample& S) { return int32(Confirmed - S.Id) >= 0; });
        return true;
    }

    void Apply(ACameraActor* Eye, USceneComponent* ViewRoot) const
    {
        FQuat Rotation = Pose.GetRotation();
        FTransform Correction = FTransform::Identity;
        const FVector Origin = Pose.GetLocation();
        if (!Pending.IsEmpty())
        {
            double YawDelta = 0., NewPitch = Pitch;
            for (const FSample& S : Pending)
            {
                YawDelta += S.Delta.X * Gain;
                NewPitch = FMath::Clamp(NewPitch + S.Delta.Y * Gain, -1.47, 1.47);
            }
            FRotator Angles = Pose.Rotator();
            Angles.Yaw += FMath::RadiansToDegrees(YawDelta);
            Angles.Pitch += FMath::RadiansToDegrees(NewPitch - Pitch);
            Rotation = Angles.Quaternion();
            const FQuat Delta = Rotation * Pose.GetRotation().Inverse();
            Correction = FTransform(Delta, Origin - Delta.RotateVector(Origin));
        }
        Eye->SetActorLocationAndRotation(Origin, Rotation);
        ViewRoot->SetWorldTransform(Correction);
    }
};

// Use Slate's position at the event, not the player controller's last tick.
// The HUD still draws the menu and the shared UI owns every button rectangle.
class SInsuranceMenuInput final : public SLeafWidget
{
public:
    SLATE_BEGIN_ARGS(SInsuranceMenuInput) {}
    SLATE_END_ARGS()

    void Construct(const FArguments&, AInsuranceController* InPlayer) { Owner = InPlayer; }
    virtual FVector2D ComputeDesiredSize(float) const override { return FVector2D::ZeroVector; }
    virtual int32 OnPaint(const FPaintArgs&, const FGeometry&, const FSlateRect&,
        FSlateWindowElementList&, int32 Layer, const FWidgetStyle&, bool) const override { return Layer; }

    virtual FReply OnMouseMove(const FGeometry& G, const FPointerEvent& E) override
    {
        return Pointer(G, E, 0);
    }
    virtual void OnMouseLeave(const FPointerEvent& Event) override
    {
        SLeafWidget::OnMouseLeave(Event);
        Hover(FVector2D(-1., -1.));
    }
    virtual FReply OnMouseButtonDown(const FGeometry& G, const FPointerEvent& E) override
    {
        return Pointer(G, E, 1);
    }
    virtual FReply OnMouseButtonDoubleClick(const FGeometry& G, const FPointerEvent& E) override
    {
        return OnMouseButtonDown(G, E);
    }
    virtual FReply OnMouseButtonUp(const FGeometry& G, const FPointerEvent& E) override
    {
        return Pointer(G, E, -1);
    }
    virtual FReply OnMouseWheel(const FGeometry& G, const FPointerEvent& E) override
    {
        return Pointer(G, E, E.GetWheelDelta() > 0 ? 4 : 5);
    }

private:
    TWeakObjectPtr<AInsuranceController> Owner;
    FVector2D Last = FVector2D(-1., -1.);
    void Hover(FVector2D Position);
    FReply Pointer(const FGeometry& G, const FPointerEvent& E, int32 Action);
};

// Unreal reports a layout-specific FKey. The simulation instead binds
// this position by its US physical code and displays the actual key legend.
struct FNumberRowKey
{
    FKey Key = EKeys::Hyphen;
    uint32 Legend = '-';
};

const FNumberRowKey& AfterZero()
{
    static FNumberRowKey Result;
#if PLATFORM_WINDOWS
    static HKL Previous = nullptr;
    HKL Layout = ::GetKeyboardLayout(0);
    if (Layout != Previous)
    {
        Previous = Layout;
        const uint32 VK = ::MapVirtualKeyExW(0x0C, MAPVK_VSC_TO_VK_EX, Layout);
        const uint32 Glyph = ::MapVirtualKeyExW(VK, MAPVK_VK_TO_CHAR, Layout) & 0xFFFF;
        Result.Key = FInputKeyManager::Get().GetKeyFromCodes(VK, Glyph);
        Result.Legend = Glyph >= 33 ? Glyph : '-';
    }
#endif
    return Result;
}

FString KeyName(FKey Key)
{
    if (Key.IsValid() && Key == AfterZero().Key) return TEXT("Minus");
    static const TMap<FKey, FString> Special{
        {EKeys::LeftShift,TEXT("Shift")}, {EKeys::RightShift,TEXT("Shift")},
        {EKeys::LeftControl,TEXT("Ctrl")}, {EKeys::RightControl,TEXT("Ctrl")},
        {EKeys::LeftAlt,TEXT("Alt")}, {EKeys::RightAlt,TEXT("Alt")},
        {EKeys::BackSpace,TEXT("Backspace")}, {EKeys::SpaceBar,TEXT("Space")},
        {EKeys::Comma,TEXT("Comma")}, {EKeys::Period,TEXT("Period")}, {EKeys::Semicolon,TEXT("Semicolon")},
        {EKeys::Slash,TEXT("Slash")}, {EKeys::Backslash,TEXT("BackSlash")}, {EKeys::Equals,TEXT("Equal")},
        {EKeys::LeftBracket,TEXT("BracketLeft")}, {EKeys::RightBracket,TEXT("BracketRight")},
        {EKeys::PageUp,TEXT("PageUp")}, {EKeys::PageDown,TEXT("PageDown")},
        {EKeys::Zero,TEXT("0")}, {EKeys::One,TEXT("1")}, {EKeys::Two,TEXT("2")},
        {EKeys::Three,TEXT("3")}, {EKeys::Four,TEXT("4")}, {EKeys::Five,TEXT("5")},
        {EKeys::Six,TEXT("6")}, {EKeys::Seven,TEXT("7")}, {EKeys::Eight,TEXT("8")},
        {EKeys::Nine,TEXT("9")}
    };
    if (const FString* Found = Special.Find(Key)) return *Found;
    return Key.ToString();
}
}

struct FInsuranceSession
{
    AInsuranceController& Player;
    ACameraActor* Eye;
    AActor* Room;
    USceneComponent* ViewRoot;
    FLocalView View;
    FSimulationLink Link;
    FSceneHUD Overlay;
    TSharedPtr<SInsuranceMenuInput> MenuInput;
    TUniquePtr<FSceneGeometry> Geometry;
    TUniquePtr<FSceneLights> Lights;
    FString State;
    float DeltaX = 0.f, DeltaY = 0.f;
    float Scale = 0.f;
    float FrameMs = 16.67f;
    float SpraySpeed = 0.f;
    bool IsTour = FParse::Param(FCommandLine::Get(), TEXT("UninsurableTour"));
    const bool IsColumn = FParse::Param(FCommandLine::Get(), TEXT("UninsurableColumn"));
    const bool IsLift = FParse::Param(FCommandLine::Get(), TEXT("UninsurableLift"));
    const bool IsWardrobe = FParse::Param(FCommandLine::Get(), TEXT("UninsurableWardrobe"));
    const bool IsFraming = FParse::Param(FCommandLine::Get(), TEXT("UninsurableFraming"));
    const bool IsPointerTest = FParse::Param(FCommandLine::Get(), TEXT("UninsurablePointer"));
    const bool LocalLook = !FParse::Param(FCommandLine::Get(), TEXT("UninsurableRemoteLook"));
    FQuat ReviewRotation = FQuat::Identity;
    int32 HoldViewFrames = 0;
    bool IsTest = IsColumn || IsLift || IsWardrobe || IsFraming || FParse::Param(FCommandLine::Get(), TEXT("UninsurableTest"));
    bool Captured = false;
    bool UsingPaths = false;
    bool PathsUnavailable = false;
    const bool CanTrace = IsRayTracingEnabled() && CanUseRayTracingShaders(GMaxRHIShaderPlatform);
    const bool CanTracePaths = CanTrace && FDataDrivenShaderPlatformInfo::GetSupportsPathTracing(GMaxRHIShaderPlatform);
    FLightingOverride Shadows{TEXT("r.RayTracing.Shadows")};
    FLightingOverride LightSamples{TEXT("r.MegaLights.DownsampleMode")};
    FLightingOverride Reflections{TEXT("r.Lumen.Reflections.DownsampleFactor")};
    FLightingOverride Checkerboard{TEXT("r.Lumen.Reflections.DownsampleCheckerboard")};
    FLightingOverride History{TEXT("r.TSR.History.ScreenPercentage")};
    FLightingOverride Radiance{TEXT("r.Lumen.Reflections.RadianceCache")};
    TLightingOverride<float> RoughDistance{TEXT("r.Lumen.Reflections.RadianceCache.MinTraceDistance")};
    TLightingOverride<float> GlossDistance{TEXT("r.Lumen.Reflections.RadianceCache.MaxTraceDistance")};
    FLightingOverride HitLighting{TEXT("r.Lumen.HardwareRayTracing.LightingMode")};
    int32 LightingStatus = -1;
    bool Done = false;
    double IgnoreMouseUntil = 0.;
    int32 Frames = 0, RoomFrames = 0;
    uint8 PreviousMap = 255;
    FString PendingPhoto;

    explicit FInsuranceSession(AInsuranceController& Controller) : Player(Controller)
    {
        UWorld* World = Player.GetWorld();
        Eye = World->SpawnActor<ACameraActor>();
        UCameraComponent* Camera = Eye->GetCameraComponent();
        Camera->SetConstraintAspectRatio(false);
        Camera->SetAspectRatio(ReferenceAspect);
        Camera->bOverrideAspectRatioAxisConstraint = true;
        Camera->SetAspectRatioAxisConstraint(AspectRatio_MaintainYFOV);
        Camera->SetEnableFirstPersonFieldOfView(false);
        Camera->SetEnableFirstPersonScale(true);
        Camera->SetFirstPersonScale(.44f);
        Player.SetViewTarget(Eye);
        Room = World->SpawnActor<AActor>();
        auto* Root = NewObject<USceneComponent>(Room);
        Room->SetRootComponent(Root);
        Root->RegisterComponent();
        ViewRoot = NewObject<USceneComponent>(Room);
        ViewRoot->SetupAttachment(Root);
        ViewRoot->RegisterComponent();
        Lights = MakeUnique<FSceneLights>(Room, ViewRoot);
        SAssignNew(MenuInput, SInsuranceMenuInput, &Player);
        MenuInput->SetVisibility(EVisibility::Collapsed);
        World->GetGameViewport()->AddViewportWidgetContent(MenuInput.ToSharedRef());
        UE_LOG(LogTemp, Display, TEXT("Uninsurable native ray shaders %d, path tracing supported %d"),
            int32(CanTrace), int32(CanTracePaths));
        if (!Link.Launch()) Quit();
    }

    ~FInsuranceSession()
    {
#if PLATFORM_MAC
        if (Captured && MacApplication) MacApplication->SetIsRightClickEmulationEnabled(true);
#endif
        if (ControlsLighting())
        {
            Shadows.Apply(false, 0);
            LightSamples.Apply(false, 0);
            Reflections.Apply(false, 0);
            Checkerboard.Apply(false, 0);
            History.Apply(false, 0);
            Radiance.Apply(false, 0);
            RoughDistance.Apply(false, 0.f);
            GlossDistance.Apply(false, 0.f);
            HitLighting.Apply(false, 0);
        }
        if (auto* Viewport = Player.GetWorld()->GetGameViewport())
            Viewport->RemoveViewportWidgetContent(MenuInput.ToSharedRef());
    }

    void Quit()
    {
        if (Done) return;
        Done = true;
        UE_LOG(LogTemp, Display, TEXT("Uninsurable session finished after %d frames"), Frames);
        if (Player.GetWorld()->WorldType != EWorldType::PIE)
            FPlatformMisc::RequestExit(false);
    }

    void PointerMode(const FString& NewState)
    {
        const bool Grab = NewState==TEXT("live") || NewState==TEXT("photo");
        if (State.IsEmpty() || Captured!=Grab)
        {
            Captured = Grab;
#if PLATFORM_MAC
            if (MacApplication) MacApplication->SetIsRightClickEmulationEnabled(!Grab);
#endif
            MenuInput->SetVisibility(Grab ? EVisibility::Collapsed : EVisibility::Visible);
            IgnoreMouseUntil = FPlatformTime::Seconds()+.12;
            Player.SetShowMouseCursor(!Grab);
            if (Grab)
                Player.SetInputMode(FInputModeGameOnly().SetConsumeCaptureMouseDown(false));
            else
                Player.SetInputMode(FInputModeGameAndUI().SetHideCursorDuringCapture(false)
                    .SetLockMouseToViewportBehavior(EMouseLockMode::DoNotLock));
            DeltaX = DeltaY = 0;
        }
        State = NewState;
    }

    void CheckFraming(const FString& Id, float VerticalFov) const
    {
        // Check the final projection, including the local player's axis rules.
        // Capture only settled poses so the camera cache has caught up.
        const ULocalPlayer* Local = Player.GetLocalPlayer();
        FSceneViewProjectionData Data;
        if (!Local || !Player.PlayerCameraManager ||
            !Local->GetProjectionData(Player.GetWorld()->GetGameViewport()->Viewport, Data) ||
            !Data.IsValidViewRectangle())
        {
            UE_LOG(LogTemp, Error, TEXT("Missing projection for %s"), *Id);
            return;
        }
        const FIntRect& Rect = Data.GetConstrainedViewRect();
        const FMinimalViewInfo& CameraView = Player.PlayerCameraManager->GetCameraCacheView();
        const double ProjectionY = Data.ProjectionMatrix.M[1][1];
        const double WorldY = FMath::RadiansToDegrees(2. * FMath::Atan(1. / ProjectionY));
        const double EyeY = FMath::RadiansToDegrees(2. * FMath::Atan(1. / (ProjectionY * CameraView.CalculateFirstPersonFOVCorrectionFactor())));
        UE_LOG(LogTemp, Display, TEXT("Uninsurable framing %s %dx%d source %.3f world %.3f first %.3f"),
            *Id, Rect.Width(), Rect.Height(), VerticalFov, WorldY, EyeY);
        if (Rect != Data.GetViewRect() || !FMath::IsNearlyEqual(WorldY, double(VerticalFov), .05) ||
            !FMath::IsNearlyEqual(EyeY, WorldY, .05))
            UE_LOG(LogTemp, Error, TEXT("Unexpected framing for %s"), *Id);
    }

    // Test the viewport hit grid and real Slate routing without moving the OS
    // cursor. Click without a preceding move, including after game capture.
    bool ClickMenu(double X, double Y)
    {
        auto* Viewport = Player.GetWorld()->GetGameViewport();
        const auto Window = Viewport->GetWindow();
        const auto Widget = Viewport->GetGameViewportWidget();
        if (!Window || !Widget || Captured) return false;
        const FGeometry& G = Widget->GetCachedGeometry();
        const FMenuLayout Layout(G.GetLocalSize());
        const FVector2D Point = G.LocalToAbsolute(Layout.Shift + FVector2D(X, Y) * Layout.Scale);
        auto& Slate = FSlateApplication::Get();
        const auto Path = Slate.LocateWindowUnderMouse(Point, {Window.ToSharedRef()});
        if (!Path.IsValid() || !Path.ContainsWidget(MenuInput.Get())) return false;
        const TSet<FKey> Held{EKeys::LeftMouseButton}, Released;
        const auto Event = [Point](const TSet<FKey>& Keys) {
            return FPointerEvent(0, Point, Point, Keys, EKeys::LeftMouseButton, 0.f, FModifierKeysState());
        };
        return Slate.RoutePointerDownEvent(Path, Event(Held)).IsEventHandled() &&
            Slate.RoutePointerUpEvent(Path, Event(Released)).IsEventHandled();
    }

    void SendLook(float X, float Y)
    {
        if (LocalLook && State == TEXT("live") && View.Gain > 0.f && View.Pending.Num() < 512)
        {
            View.Pending.Add({++View.Sequence, FVector2D(X, Y)});
            Link.Send(FString::Printf(TEXT("M 0 0 %.3f %.3f %u\n"), X, -Y, View.Sequence));
            View.Apply(Eye, ViewRoot);
        }
        else Link.Send(FString::Printf(TEXT("M 0 0 %.3f %.3f\n"), X, -Y));
    }

    void ReviewPointer(uint8 Map, uint8 Flags, uint8 Indirect)
    {
        bool OK = true;
        const bool Subpage = (Flags & 8) != 0;
        // Open each new renderer option through Slate and check the returned
        // packet before restoring it. Continue the regular menu tour afterwards.
        switch (Frames)
        {
            case 20: OK = !Subpage && ClickMenu(160, 757); break;
            case 25:
                FScreenshotRequest::RequestScreenshot(FPaths::ConvertRelativePathToFull(
                    FPaths::ScreenShotDir()/TEXT("Review-settings.png")), false, false);
                OK = Subpage && (!ControlsLighting() || ClickMenu(825, 506));
                break;
            case 30:
                if (ControlsLighting()) OK = ((Flags>>5)&3)==2 && (LightingStatus&15)==0 && ClickMenu(1400, 506);
                break;
            case 35: OK = (Flags&96)==0 && ClickMenu(1400, 563); break;
            case 40: OK = (Indirect>>2)==1 && !(LightingStatus&2) && ClickMenu(1253, 563); break;
            case 44: OK = (Indirect>>2)==0 && ClickMenu(1253, 563); break;
            case 47:
                OK = (Indirect>>2)==(ControlsLighting() && CanTrace ? 3 : 2) &&
                    (!ControlsLighting() || !CanTrace || (LightingStatus&32)) && ClickMenu(1400, 563);
                break;
            case 50: OK = (Indirect>>2)==0 && !(LightingStatus&32) && ClickMenu(1400, 620); break;
            case 53: OK = (Flags&128)!=0 && ClickMenu(825, 620); break;
            case 56: OK = Subpage && !(Flags&128) && ClickMenu(1428, 114); break;
            case 62: OK = !Subpage && ClickMenu(550, 475); break;
            case 68: OK = Map == 1 && ClickMenu(352, 475); break;
            case 74: OK = Map == 0 && ClickMenu(330, 688); break;
            case 82:
                OK = State == TEXT("live") && Captured;
                Link.Send(TEXT("K 1 Escape\nK 0 Escape\n"));
                break;
            case 90: OK = State == TEXT("pause") && ClickMenu(320, 450); break;
            case 98:
                OK = State == TEXT("live") && Captured;
                if (!OK) break;
                UE_LOG(LogTemp, Display, TEXT("Uninsurable Slate pointer passed"));
                if (!LocalLook) { Quit(); return; }
                // Deliberately hold incoming scene data for four viewport ticks.
                // The camera must turn now, then converge without a second turn.
                HoldViewFrames = 4;
                ReviewRotation = Eye->GetActorQuat();
                break;
            default:
                if (Frames <= 98 || (!View.Pending.IsEmpty() && Frames < 140)) return;
                OK = View.Pending.IsEmpty() && ViewRoot->GetComponentTransform().Equals(FTransform::Identity)
                    && Eye->GetActorQuat().AngularDistance(ReviewRotation) < .008;
                if (OK) UE_LOG(LogTemp, Display, TEXT("Uninsurable local look passed with four held viewport ticks"));
                Quit();
                break;
        }
        if (!OK)
        {
            UE_LOG(LogTemp, Error, TEXT("Uninsurable Slate pointer failed at %d map %d %s"), Frames, Map, *State);
            Quit();
        }
    }

    void Review(uint8 Map, float VerticalFov)
    {
        if (!IsTest && !IsTour) return;
        const auto Capture = [this, VerticalFov](const FString& Id)
        {
            if (IsFraming) CheckFraming(Id, VerticalFov);
            FScreenshotRequest::RequestScreenshot(FPaths::ConvertRelativePathToFull(
                FPaths::ScreenShotDir()/ (TEXT("Review-")+Id+TEXT(".png"))), false, false);
        };
        if (IsLift)
        {
            // Start Free Play. Walk across the sill and operate both buttons through the normal key path.
            switch (Frames)
            {
                case 28: Link.Send(TEXT("K 1 Tab\nK 0 Tab\nK 1 Enter\nK 0 Enter\n")); break;
                case 54: Capture(TEXT("lift-call")); break;
                case 60: Link.Send(TEXT("B 1 1\nB 0 1\n")); break;
                case 100: Capture(TEXT("lift-dent")); break;
                case 105: Link.Send(TEXT("K 1 F\nK 0 F\n")); break;
                case 178: Capture(TEXT("lift-print")); break;
                case 558: Capture(TEXT("lift-open")); break;
                case 565: Link.Send(TEXT("K 1 W\n")); break;
                case 630: Link.Send(TEXT("K 0 W\n")); break;
                case 648: Capture(TEXT("lift-inside")); break;
                case 675: Link.Send(TEXT("K 1 F\nK 0 F\n")); break;
                case 700: Capture(TEXT("lift-close")); break;
                case 756: Capture(TEXT("lift-blocked")); break;
                case 810: Capture(TEXT("lift-retry")); break;
                case 980: Capture(TEXT("lift-resume")); break;
                case 1033: Capture(TEXT("lift-end")); break;
                case 1042: Quit(); break;
            }
            return;
        }
        if (IsWardrobe || IsFraming)
        {
            // Drive the normal input path and let the pose and temporal history settle.
            if (Frames == 28) Link.Send(TEXT("K 1 Tab\nK 0 Tab\nK 1 Enter\nK 0 Enter\n"));
            if (Frames == 55) Capture(IsFraming ? TEXT("frame-single") : TEXT("pose-0"));
            if (Frames == 58) Link.Send(TEXT("K 1 F\n"));
            if (Frames == 86) Capture(IsFraming ? TEXT("frame-open") : TEXT("pose-open"));
            if (Frames == 89) Link.Send(TEXT("K 0 F\n"));
            if (IsFraming)
            {
                if (Frames == 112) Link.Send(TEXT("B 1 2\n"));
                if (Frames == 130) Capture(TEXT("frame-near"));
                if (Frames == 133) Link.Send(TEXT("B 0 2\n"));
                if (Frames == 148) Link.Send(TEXT("K 1 P\nK 0 P\n"));
                if (Frames == 164) Capture(TEXT("frame-photo"));
                if (Frames == 167) Link.Send(TEXT("Portrait side\n"));
                if (Frames == 181) Capture(TEXT("frame-side"));
                if (Frames == 184) Link.Send(TEXT("Portrait face\n"));
                if (Frames == 198) Capture(TEXT("frame-face"));
                if (Frames == 201) Link.Send(TEXT("K 1 P\nK 0 P\n"));
                if (Frames == 205) Link.Send(TEXT("K 1 1\nK 0 1\n"));
                if (Frames == 230) Capture(TEXT("frame-pair"));
                if (Frames == 236) Quit();
                return;
            }
            constexpr TCHAR Keys[] = TEXT("1223344567890-");
            constexpr int32 KeyCount = UE_ARRAY_COUNT(Keys) - 1;
            const int32 Step = Frames - 112;
            constexpr int32 Interval = 25;
            if (Step >= 0 && Step / Interval < KeyCount)
            {
                const int32 Index = Step / Interval;
                if (Step % Interval == 0)
                {
                    const FString Name = Keys[Index] == '-' ? KeyName(AfterZero().Key) : FString::Chr(Keys[Index]);
                    Link.Send(FString::Printf(TEXT("K 1 %s\nK 0 %s\n"), *Name, *Name));
                }
                if (Step % Interval == Interval - 2)
                    Capture(FString::Printf(TEXT("pose-%d"), Index + 1));
            }
            if (Step == Interval * KeyCount) Link.Send(TEXT("K 1 G\n"));
            if (Step == Interval * KeyCount + 20) Capture(TEXT("pose-quick"));
            if (Step == Interval * KeyCount + 27) Quit();
            return;
        }
        if (IsColumn)
        {
            if (Frames == 28) Link.Send(TEXT("K 1 Tab\nK 0 Tab\nK 1 Enter\nK 0 Enter\n"));
            if (Frames == 60) Capture(TEXT("pillar"));
            if (Frames == 143) Capture(TEXT("chips"));
            if (Frames == 310) Capture(TEXT("steel"));
            if (Frames == 322) Quit();
            return;
        }
        if (IsTour)
        {
            if (RoomFrames == 28) Capture(FString::Printf(TEXT("map-%d"), Map));
            if (RoomFrames == 33) Link.Send(TEXT("K 1 Enter\nK 0 Enter\n"));
            if (Map == 2 && (RoomFrames == 49 || RoomFrames == 57)) Link.Send(TEXT("W\n"));
            if (RoomFrames == 61) Capture(FString::Printf(TEXT("game-%d"), Map));
            if (RoomFrames == 65) Link.Send(TEXT("K 1 Escape\nK 0 Escape\n"));
            if (RoomFrames == 69) Link.Send(TEXT("H\n"));
            if (RoomFrames == 74)
            {
                if (Map == 6) Quit();
                else Link.Send(TEXT("K 1 Right\nK 0 Right\n"));
            }
            if (RoomFrames > 120) Quit();
            return;
        }
        switch (Frames)
        {
            case 32: Capture(TEXT("menu")); break;
            case 37: Link.Send(TEXT("K 1 Tab\nK 0 Tab\nK 1 Enter\nK 0 Enter\n")); break;
            case 65: Capture(TEXT("live")); break;
            case 70: Link.Send(TEXT("D\n")); break;
            case 90: Capture(TEXT("fracture")); break;
            case 98: Link.Send(TEXT("K 1 P\nK 0 P\n")); break;
            case 112: Capture(TEXT("photo")); break;
            case 120: if (!UsingPaths) Quit(); break;
            case 228: Capture(TEXT("paths")); break;
            case 237: Link.Send(TEXT("K 1 P\nK 0 P\n")); break;
            case 245: Quit(); break;
        }
    }

    bool ControlsLighting() const
    {
#if PLATFORM_WINDOWS
        return Player.GetWorld()->WorldType == EWorldType::Game && GDynamicRHI &&
            GDynamicRHI->GetInterfaceType() == ERHIInterfaceType::D3D12;
#else
        return false;
#endif
    }

    void Lighting(UCameraComponent* Camera, uint8 Map, uint8 Quality, uint8 Flags, uint8 Indirect,
        float Hurt, float Speed, bool Photo, float Pixels, float OutputPixels)
    {
        static const auto* Supported = IConsoleManager::Get().FindConsoleVariable(TEXT("r.MegaLights.Supported"));
        static const auto* Allowed = IConsoleManager::Get().FindConsoleVariable(TEXT("r.MegaLights.Allowed"));
        static const auto* Diffuse = IConsoleManager::Get().FindConsoleVariable(TEXT("r.Lumen.DiffuseIndirect.Allow"));
        static const auto* Specular = IConsoleManager::Get().FindConsoleVariable(TEXT("r.Lumen.Reflections.Allow"));
        // Auto uses UE's many-light pass on High. On retains per-light RT
        // shadows. Off selects virtual shadow maps and screen space effects.
        const int32 Mode = (Flags >> 5) & 3;
        const int32 GI = Indirect & 3, Mirror = (Indirect >> 2) & 3;
        const bool Off = ControlsLighting() && Mode == 2;
        const bool Mega = ControlsLighting() && Mode == 0 && CanTrace && Quality == 2 && !Photo
            && GMaxRHIShaderPlatform == SP_PCD3D_SM6 && LightingEnabled(Supported) && LightingEnabled(Allowed);
        const bool WantLumen = GI != 1 && (Quality >= 2 || GI >= 2);
        const bool Lumen = !Off && WantLumen && LightingEnabled(Diffuse);
        const bool MirrorLumen = !Off && (Mirror == 0 ? WantLumen : Mirror >= 2) && LightingEnabled(Specular);
        const bool UseCache = ControlsLighting() && CanTrace && MirrorLumen && Mirror == 3 && !Photo;
        if (ControlsLighting())
        {
            Camera->PostProcessSettings.bOverride_bMegaLights = true;
            Camera->PostProcessSettings.bMegaLights = Mega;
            Shadows.Apply(Off, 0);
            // At dual UHD the 2x1 pattern still traces more than four
            // million cells at 77%. Use UE's 2x2 MegaLights default here.
            const bool Wide = OutputPixels >= 2.f * 3840.f * 2160.f;
            LightSamples.Apply(Mega, Wide ? 2 : 1);
            // At 7680 x 2160 the previous 200% TSR history alone held 66M
            // pixels. Keep output-sized history for High on very large displays.
            History.Apply(Wide && Quality == 2 && Mode != 1 && !Photo, 100);
            // Keep the full hit lighting path unless Surface Cache was chosen.
            // Reuse screen probe radiance for distant, rough reflections.
            HitLighting.Apply(UseCache, 0);
            Radiance.Apply(Mega && MirrorLumen, 1);
            // In these rooms the default 10–50 m reaches across most of
            // the building. For Auto, reuse probe lighting beyond 1.8–16 m
            // according to roughness. Mirror-like rays still trace in full.
            const bool LocalReflections = Mega && MirrorLumen && Lumen && Mirror == 0;
            RoughDistance.Apply(LocalReflections, 180.f);
            GlossDistance.Apply(LocalReflections, 1600.f);
            Reflections.Apply(Mega && MirrorLumen, 2);
            Checkerboard.Apply(Mega && MirrorLumen, !Wide && Pixels < 3840.f * 2160.f ? 1 : 0);
        }
        FSceneLights::Grade(Camera, Map, Quality, Lumen, MirrorLumen, Hurt, Speed);
        const bool RT = CanTrace && LightingEnabled(Shadows.Var);
        const int32 Status = int32(Lumen) | (int32(MirrorLumen)<<1) | (int32(Mega)<<2) |
            (int32(RT)<<3) | (int32(ControlsLighting())<<4) |
            (int32(UseCache && HitLighting.Var && HitLighting.Var->GetInt()==0)<<5);
        if (Status != LightingStatus)
        {
            LightingStatus = Status;
            UE_LOG(LogTemp, Display, TEXT("Uninsurable lighting GI %d reflections %d MegaLights %d RT shadows %d surface cache %d"),
                int32(Lumen), int32(MirrorLumen), int32(Mega), int32(RT), int32((Status&32)!=0));
        }
    }

    void ApplyView(const FTransform& Pose, float Fov)
    {
        View.Pose = Pose;
        View.Apply(Eye, ViewRoot);
        // MaintainYFOV applies the viewport aspect once, even during a resize.
        // Using W/H here as well would halve the on-screen height at 32:9.
        Eye->GetCameraComponent()->SetFieldOfView(FMath::RadiansToDegrees(2.f*FMath::Atan(
            FMath::Tan(.5f*FMath::DegreesToRadians(Fov))*ReferenceAspect)));
    }

    bool ReceiveMovement(FSceneReader& Reader)
    {
        if (!Geometry || State != TEXT("live")) return false;
        const FTransform Pose = Reader.Transform();
        if (!View.Feedback(Reader)) return false;
        const float Fov = Reader.F32();
        if (!Reader.Good() || Fov <= 0.f || Fov > 170.f) return false;
        int32 Changes = 0;
        while (Reader.Good())
        {
            const uint8 Op = Reader.U8();
            if (!Op) break;
            if ((Op != 3 && Op != 5) || !Geometry->Read(Op, Reader)) return false;
            ++Changes;
        }
        if (!Reader.Good()) return false;
        ApplyView(Pose, Fov);
        // No scene ACK, light expiry, overlay reset or frame review here.
        UE_LOG(LogTemp, Verbose, TEXT("Uninsurable movement %d changes after scene %d"), Changes, Frames);
        return true;
    }

    bool Receive(FSceneReader& Reader)
    {
        const uint8 Flags=Reader.U8();
        if (Flags == 255) return ReceiveMovement(Reader);
        const uint8 Map=Reader.U8(), Quality=Reader.U8(), Indirect=Reader.U8();
        const float Percentage = Reader.F32();
        const FString NewState = Reader.Str();
        const FTransform Pose = Reader.Transform();
        const float Fov=Reader.F32(), Hurt=Reader.F32(), Speed=Reader.F32();
        if (!Reader.Good() || Map>6 || Fov<=0 || Fov>170) return false;
        if ((Flags & 1) || !Geometry) Geometry = MakeUnique<FSceneGeometry>(Room, ViewRoot);
        Overlay.Reset();
        Overlay.SetOverlay(NewState!=TEXT("live") && NewState!=TEXT("photo"), (Flags&8)!=0);
        int32 Counts[33]{};
        while (Reader.Good())
        {
            const uint8 Op=Reader.U8();
            if (Op==0) break;
            if (Op>32) return false;
            Counts[Op]++;
            const bool Ok = (Op<=8 || (Op>=24 && Op<=26)) ? Geometry->Read(Op,Reader) :
                Op==20 ? Lights->Read(Reader) : Op==21 ? Lights->Environment(Reader) :
                Op==22 ? Geometry->Motion(Reader, Lights->SimulationTime) :
                Op==23 ? View.Feedback(Reader) : Overlay.Read(Op,Reader);
            if (!Ok)
            {
                UE_LOG(LogTemp,Error,TEXT("Invalid scene command %d at frame %d, %d bytes left"),Op,Frames,Reader.Remaining());
                return false;
            }
        }
        if (!Reader.Good()) return false;
        Geometry->Animate(Lights->SimulationTime);
        if (!Counts[24]) Geometry->UpdateSprays(0.f, true);
        SpraySpeed = NewState==TEXT("live") ? FMath::Clamp(Speed,0.f,1.f) : 0.f;
        Lights->FinishFrame();
        ++Frames;
        RoomFrames = (Map==PreviousMap) ? RoomFrames+1 : 1;
        PreviousMap = Map;
        if (RoomFrames==1 || State!=NewState || (IsTest && Frames>=70 && Frames<=75))
            UE_LOG(LogTemp,Display,TEXT("Uninsurable %d map %d %s, meshes %d new %d moved %d batches %d removed %d lights %d texts %d"),
                Frames,Map,*NewState,Counts[1],Counts[2],Counts[3],Counts[4],Counts[6],Counts[20],Counts[30]);
        PointerMode(NewState);
        int32 W,H;
        Player.GetViewportSize(W,H);
        if ((Flags & 1) || !Counts[23] || State != TEXT("live")) View.Pending.Reset();
        if (!Counts[23]) View.Gain = 0.f;
        ApplyView(Pose, Fov);
        UCameraComponent* Camera = Eye->GetCameraComponent();
        Lighting(Camera, Map, Quality, Flags, Indirect, Hurt, Speed, NewState==TEXT("photo"),
            float(W)*H*Percentage*Percentage, float(W)*H);
        if (Percentage != Scale)
        {
            Scale = Percentage;
            if (auto* CVar = IConsoleManager::Get().FindConsoleVariable(TEXT("r.ScreenPercentage")))
                CVar->Set(FMath::Clamp(Scale, .5f, 1.f)*100.f, ECVF_SetByCode);
        }
        // Interactive play stays in deferred mode. Path tracing accumulates
        // samples only on a frozen photo. Never force it on an unsupported RHI.
        auto* Viewport = Player.GetWorld()->GetGameViewport();
        const bool RequestPaths = CanTracePaths && !PathsUnavailable && NewState==TEXT("photo") && Speed >= 1.f &&
            ((Flags & 128) || (Indirect & 3)==3 || FParse::Param(FCommandLine::Get(),TEXT("UninsurablePath")));
        if (UsingPaths != RequestPaths)
        {
            Viewport->SetViewMode(RequestPaths ? VMI_PathTracing : VMI_Lit, GLog);
            UsingPaths = Viewport->EngineShowFlags.PathTracing;
            if (RequestPaths && !UsingPaths) PathsUnavailable = true;
            UE_LOG(LogTemp, Display, TEXT("Uninsurable photo paths %d"), int32(Viewport->EngineShowFlags.PathTracing));
        }
        if ((Flags & 16)!=0)
        {
            const FString Dir = FPaths::ConvertRelativePathToFull(FPaths::ScreenShotDir());
            IFileManager::Get().MakeDirectory(*Dir,true);
            FPlatformProcess::ExploreFolder(*Dir);
        }
        if ((Flags & 2)!=0) Player.ConsoleCommand(TEXT("fullscreen"));
        if ((Flags & 4)!=0)
        {
            PendingPhoto = FPaths::ConvertRelativePathToFull(FPaths::ScreenShotDir() /
                (TEXT("Uninsurable-")+FGuid::NewGuid().ToString(EGuidFormats::Digits)+TEXT(".png")));
            FScreenshotRequest::RequestScreenshot(PendingPhoto,false,false);
        }
        const bool Fullscreen = Player.GetWorld()->GetGameViewport()->IsFullScreenViewport();
        if (IsPointerTest) ReviewPointer(Map, Flags, Indirect);
        else Review(Map, Fov);
        Link.Send(FString::Printf(TEXT("A %.3f %d %d %d %d %d %d %u\n"), FrameMs, W,H,int32(Fullscreen),
            int32(CanTrace), int32(CanTracePaths && !PathsUnavailable), LightingStatus, AfterZero().Legend));
        return true;
    }

    void Tick(float Dt)
    {
        if (Done) return;
        // Sample actual viewport ticks, including repeats while a new scene
        // packet is on its way. Omit the synchronous PNG readbacks.
        if (IsColumn && ((Frames >= 65 && Frames < 142) || (Frames >= 265 && Frames < 307)))
        {
            const int32 Draws = GNumDrawCallsRHI[0];
            UE_LOG(LogTemp, Display, TEXT("Uninsurable column %d %.3f ms RHI draws %s"),
                Frames, Dt * 1000.f, Draws > 0 ? *FString::FromInt(Draws) : TEXT("unavailable"));
        }
        FrameMs = FMath::Lerp(FrameMs,FMath::Clamp(Dt*1000.f,.5f,999.f),.1f);
        if (HoldViewFrames > 0)
        {
            SendLook(14.f, 6.f);
            if (Eye->GetActorQuat().AngularDistance(ReviewRotation) < .01)
            {
                UE_LOG(LogTemp, Error, TEXT("Uninsurable view stalled without a world packet"));
                Quit();
            }
            ReviewRotation = Eye->GetActorQuat();
            --HoldViewFrames;
            return;
        }
        if (Captured && (DeltaX!=0 || DeltaY!=0) && !IsTest && !IsTour && !IsPointerTest)
            SendLook(DeltaX, DeltaY);
        DeltaX=DeltaY=0;
        if (!PendingPhoto.IsEmpty() && !FScreenshotRequest::IsScreenshotRequested())
        {
            Link.Send(FPaths::FileExists(PendingPhoto) ? TEXT("P 1\n") : TEXT("P 0\n"));
            PendingPhoto.Empty();
        }
        const int32 Before = Frames;
        if (!Link.Pump([this](FSceneReader& Frame){ return Receive(Frame); })) Quit();
        else if (Frames == Before && Geometry && !IsTest && !IsTour && !IsPointerTest &&
            !Geometry->UpdateSprays(Dt * SpraySpeed, false)) Quit();
    }
};

void SInsuranceMenuInput::Hover(FVector2D Position)
{
    auto* Session = Owner.IsValid() ? Owner->Session : nullptr;
    if (!Session || Session->Captured || Session->IsTest || Session->IsTour || Last == Position) return;
    Last = Position;
    Session->Link.Send(FString::Printf(TEXT("M %.2f %.2f 0 0\n"), Position.X, Position.Y));
}

FReply SInsuranceMenuInput::Pointer(const FGeometry& G, const FPointerEvent& E, int32 Action)
{
    auto* Session = Owner.IsValid() ? Owner->Session : nullptr;
    const FMenuLayout Layout(G.GetLocalSize());
    if (!Session || Session->Captured || Session->IsTest || Session->IsTour || Layout.Scale <= 0.)
        return FReply::Unhandled();
    const FVector2D Pos = (G.AbsoluteToLocal(E.GetScreenSpacePosition()) - Layout.Shift) / Layout.Scale;
    if (!Action)
    {
        Hover(Pos);
        return FReply::Handled();
    }
    const FKey Key = E.GetEffectingButton();
    const int32 Button = Action >= 4 ? Action : Key == EKeys::LeftMouseButton ? 1 :
        Key == EKeys::RightMouseButton ? 2 : Key == EKeys::MiddleMouseButton ? 3 :
        Key == EKeys::ThumbMouseButton ? 8 : Key == EKeys::ThumbMouseButton2 ? 9 : 0;
    if (!Button) return FReply::Unhandled();
    Last = Pos;
    Session->Link.Send(FString::Printf(TEXT("B %d %d %.2f %.2f\n"), int32(Action > 0), Button, Pos.X, Pos.Y));
    if (Action >= 4) Session->Link.Send(FString::Printf(TEXT("B 0 %d\n"), Button));
    return FReply::Handled();
}

AInsuranceGameMode::AInsuranceGameMode()
{
    DefaultPawnClass = nullptr;
    PlayerControllerClass = AInsuranceController::StaticClass();
    HUDClass = AInsuranceHUD::StaticClass();
}

AInsuranceController::AInsuranceController()
{
    bAutoManageActiveCameraTarget = false;
}

void AInsuranceController::BeginPlay()
{
    Super::BeginPlay();
    if (IsLocalPlayerController()) Session = new FInsuranceSession(*this);
}

void AInsuranceController::EndPlay(const EEndPlayReason::Type Reason)
{
    delete Session;
    Session = nullptr;
    Super::EndPlay(Reason);
}

void AInsuranceController::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (Session) Session->Tick(DeltaSeconds);
}

bool AInsuranceController::InputKey(const FInputKeyEventArgs& Params)
{
    if (!Session) return Super::InputKey(Params);
    FKey Key=Params.Key;
    if (Key==EKeys::MouseX || Key==EKeys::MouseY)
    {
        if (!Session->Captured || Session->IsTest || Session->IsTour ||
            FPlatformTime::Seconds() < Session->IgnoreMouseUntil) return true;
        (Key==EKeys::MouseX ? Session->DeltaX : Session->DeltaY) += Params.AmountDepressed;
        return true;
    }
    if (Params.Event!=IE_Pressed && Params.Event!=IE_Released && Params.Event!=IE_DoubleClick)
        return Super::InputKey(Params);
    const int32 Pressed = Params.Event!=IE_Released;
    const int32 Button = Key==EKeys::LeftMouseButton ? 1 : Key==EKeys::RightMouseButton ? 2 :
        Key==EKeys::MiddleMouseButton ? 3 : Key==EKeys::ThumbMouseButton ? 8 :
        Key==EKeys::ThumbMouseButton2 ? 9 : Key==EKeys::MouseScrollUp ? 4 : Key==EKeys::MouseScrollDown ? 5 : 0;
    if (Button)
    {
        // A release may arrive after opening the pause menu with a button held.
        if (Session->Captured || !Pressed)
            Session->Link.Send(FString::Printf(TEXT("B %d %d\n"),Pressed,Button));
    }
    else if (!Key.IsGamepadKey()) Session->Link.Send(FString::Printf(TEXT("K %d %s\n"),Pressed,*KeyName(Key)));
    else return Super::InputKey(Params);
    return true;
}

void AInsuranceHUD::DrawHUD()
{
    Super::DrawHUD();
    auto* PC = Cast<AInsuranceController>(GetOwningPlayerController());
    if (Canvas && PC && PC->Session) PC->Session->Overlay.Draw(this, Canvas);
}
