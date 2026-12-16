#include "SceneLights.h"
#include "SceneReader.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Camera/CameraComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/RectLightComponent.h"
#include "Components/SpotLightComponent.h"
#include "Components/SkyLightComponent.h"
#include "Engine/TextureCube.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "GameFramework/Actor.h"
#include "Materials/MaterialInterface.h"

FSceneLights::FSceneLights(AActor* InOwner, USceneComponent* InViewRoot) : Owner(InOwner), ViewRoot(InViewRoot)
{
    // A small neutral hemisphere is the room's indirect fill. Never capture
    // the intact scene into it, or broken lights and walls would live on.
    constexpr int32 Size = 16;
    UTextureCube* Dome = UTextureCube::CreateTransient(Size, Size, PF_B8G8R8A8);
    Dome->SRGB = false;
    auto& Bulk = Dome->GetPlatformData()->Mips[0].BulkData;
    FMemory::Memset(Bulk.Lock(LOCK_READ_WRITE), 255, 6 * Size * Size * sizeof(FColor));
    Bulk.Unlock();
    Dome->UpdateResource();
    Sky = NewObject<USkyLightComponent>(Owner);
    Sky->SetupAttachment(Owner->GetRootComponent());
    Sky->SetMobility(EComponentMobility::Movable);
    Sky->SourceType = SLS_SpecifiedCubemap;
    Sky->CubemapResolution = Size;
    Sky->SetCubemap(Dome);
    Sky->SetLowerHemisphereColor(FLinearColor(.32f,.34f,.35f));
    Sky->RegisterComponent();

    Fog = NewObject<UExponentialHeightFogComponent>(Owner);
    Fog->SetupAttachment(Owner->GetRootComponent());
    Fog->SetFogDensity(.012f);
    Fog->SetVolumetricFog(true);
    Fog->SetVolumetricFogDistance(6500.f);
    Fog->SetVolumetricFogScatteringDistribution(.38f);
    Fog->SetFogInscatteringColor(FLinearColor(.025f,.032f,.037f));
    Fog->RegisterComponent();
}

FSceneLights::~FSceneLights()
{
    for (auto& Pair : Sources) Pair.Value->DestroyComponent();
}

bool FSceneLights::Environment(FSceneReader& Reader)
{
    auto Color = [&Reader]()
    {
        const uint32 C = Reader.U32();
        return FColor(C>>24,C>>16,C>>8,C);
    };
    const FLinearColor Fill = FLinearColor::FromSRGBColor(Color());
    const float Energy = Reader.F32();
    const FLinearColor Mist = FLinearColor::FromSRGBColor(Color());
    const FColor Albedo = Color();
    const float Density = Reader.F32();
    if (!Reader.Good()) return false;
    Sky->SetLightColor(Fill);
    Sky->SetIntensity(FMath::Clamp(Energy * 3.9f, .04f, .85f));
    Fog->SetFogInscatteringColor(Mist * .16f);
    Fog->SetVolumetricFogAlbedo(Albedo);
    Fog->SetFogDensity(FMath::Clamp(Density * 1.65f,.004f,.035f));
    return true;
}

bool FSceneLights::Read(FSceneReader& Reader)
{
    const uint32 Id = Reader.U32();
    const uint8 Type = Reader.U8();
    const FTransform Pose = Reader.Transform();
    const uint32 C = Reader.U32();
    const FLinearColor Color = FLinearColor::FromSRGBColor(FColor(C>>24,C>>16,C>>8,C));
    const float Power = Reader.F32(), Range = Reader.F32()*100.f, Angle = Reader.F32();
    const float Radius = Reader.F32()*100.f;
    const uint8 Flags = Reader.U8();
    const bool Shadow = (Flags & 1) != 0;
    const bool EyeFill = (Flags & 0x80) != 0;
    const uint8 Window = (Flags & 0x7f) >> 1;
    const float Specular = Reader.F32(), Scattering = Reader.F32();
    const float Width = Type==3 ? Reader.F32()*100.f : 0.f;
    const float Height = Type==3 ? Reader.F32()*100.f : 0.f;
    if (Type==3 && (Width<=0.f || Height<=0.f || Width>500.f || Height>500.f)) return false;
    if (EyeFill && (Type!=0 || Window!=0 || Shadow)) return false;
    if (!Reader.Good() || Type>3 || Window>3 || (Window==3 && Type!=0) || Active.Num()>=4096) return false;

    Active.Add(Id);
    ULightComponent*& Light = Sources.FindOrAdd(Id);
    // A detail-level change can swap the fixture type without a room reset.
    if (Light && (Light->IsA<URectLightComponent>() != (Type==3) || Light->LightingChannels.bChannel1 != EyeFill))
    {
        Light->DestroyComponent();
        Light = nullptr;
    }
    const bool IsNew = !Light;
    if (IsNew)
    {
        if (Type == 3) Light = NewObject<URectLightComponent>(Owner);
        else if (Type == 2) Light = NewObject<UDirectionalLightComponent>(Owner);
        else if (Type == 1) Light = NewObject<USpotLightComponent>(Owner);
        else Light = NewObject<UPointLightComponent>(Owner);
        Light->SetMobility(EComponentMobility::Movable);
        Light->SetupAttachment(EyeFill ? ViewRoot : Owner->GetRootComponent());
        if (auto* Local = Cast<ULocalLightComponent>(Light))
            Local->SetIntensityUnits(ELightUnits::Candelas);
        if (EyeFill)
        {
            // Channels filter direct opaque lighting only. Also exclude the
            // fill from the other passes so moving the eye never lights a wall.
            Light->SetLightingChannels(false, true, false);
            Light->SetAffectTranslucentLighting(false);
            Light->SetAffectGlobalIllumination(false);
            Light->SetAffectReflection(false);
        }
        // Restrict contact rays to the last few centimetres around small
        // details, supplementing full-length shadows on structural lights.
        Light->ContactShadowLengthInWS = true;
        Light->ContactShadowLength = (Type==2 || Window==1 || Window==2) ? 9.f : 0.f;
        Light->ContactShadowCastingIntensity = .76f;
        Light->ContactShadowNonCastingIntensity = .43f;
        if (auto* Area = Cast<URectLightComponent>(Light))
        {
            Area->SetSourceWidth(Width);
            Area->SetSourceHeight(Height);
            Area->SetBarnDoorAngle(FMath::Clamp(Angle, 20.f, 80.f));
            Area->SetBarnDoorLength(Height < 50.f ? 6.f : 26.f);
        }
        if (Window == 3)
        {
            // A real projection on every receiver. Occlusion, a falling
            // fixture or a destroyed light affect its entire contribution.
            if (auto* Pool = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Surfaces/M_Caustics.M_Caustics")))
            {
                auto* Pattern = UMaterialInstanceDynamic::Create(Pool, Light);
                Light->SetLightFunctionMaterial(Pattern);
                Caustics.Add(Id, Pattern);
            }
        }
        else if (Window && Type == 1)
        {
            const TCHAR* Mask = Window == 1 ? TEXT("/Game/Surfaces/M_Mullions.M_Mullions")
                                            : TEXT("/Game/Surfaces/M_Louvers.M_Louvers");
            if (auto* Aperture = LoadObject<UMaterialInterface>(nullptr, Mask))
                Light->SetLightFunctionMaterial(Aperture);
        }
    }
    if (Window == 3)
        if (auto* Pattern = Caustics.FindRef(Id).Get())
            Pattern->SetScalarParameterValue(TEXT("SimTime"), SimulationTime);
    Light->SetRelativeLocationAndRotation(Pose.GetLocation(), Pose.GetRotation());
    Light->SetLightColor(Color);
    Light->SetCastShadows(Shadow);
    // Secondary fills have a tiny source radius. Let the luminous fixtures
    // show up in the polished stone without painting a second white disc.
    Light->SetSpecularScale(Type == 0 ? FMath::Clamp(Specular, 0.f, 1.f)
                                    : FMath::Sqrt(FMath::Clamp(Specular, 0.f, 1.f)));
    Light->SetVolumetricScatteringIntensity(EyeFill ? 0.f : FMath::Clamp(Scattering, 0.f, 2.f));
    Light->SetIndirectLightingIntensity(EyeFill ? 0.f : (Shadow ? 1.28f : 1.f));
    // Wide ceiling diffusers overlap across the centre aisle. Preserve
    // shadow detail inside a fracture and the colder pools at the sides.
    float Scale = Type==2 ? 3.f : Type==1 ? 14.f : 12.f;
    if (Window) Scale = Window==3 ? 26.f : 18.f;
    if (Type==3) Scale = Height<50.f ? 10.f : Width<180.f ? 5.85f : 7.5f;
    // At 30 to 40 cm, 0.17 source power gives roughly 0.5 to 0.95 lux.
    if (EyeFill) Scale = .5f;
    Light->SetIntensity(Power*Scale);
    if (auto* Local = Cast<ULocalLightComponent>(Light))
        Local->SetAttenuationRadius(FMath::Max(1.f,Range));
    if (auto* Bulb = Cast<UPointLightComponent>(Light))
    {
        Bulb->SetSourceRadius(EyeFill ? 8.f : FMath::Clamp(Radius, 3.f, 44.f));
        Bulb->SetSoftSourceRadius(EyeFill ? 5.f : (Type == 0 && Specular < .1f ? 18.f : 0.f));
        if (auto* Spot = Cast<USpotLightComponent>(Bulb))
        {
            Spot->SetOuterConeAngle(Angle);
            Spot->SetInnerConeAngle(Angle*.51f);
        }
    }
    if (IsNew) Light->RegisterComponent();
    return true;
}

void FSceneLights::FinishFrame()
{
    for (auto It=Sources.CreateIterator(); It; ++It)
    {
        if (!Active.Contains(It.Key()))
        {
            Caustics.Remove(It.Key());
            It.Value()->DestroyComponent();
            It.RemoveCurrent();
        }
    }
    Active.Reset();
}

void FSceneLights::Grade(UCameraComponent* Camera, uint8 Room, uint8 Quality, bool Lumen, bool LumenReflections, float Hurt, float Speed)
{
    FPostProcessSettings& Settings = Camera->PostProcessSettings;
    const bool High = Quality >= 2, Ultra = Quality == 3;
    // Keep material colours consistent across the seven sets, including very
    // bright emitters, without letting one short flash close the iris.
#define SET_PP(Field, Value) Settings.bOverride_##Field = true; Settings.Field = Value
    SET_PP(DynamicGlobalIlluminationMethod, Lumen ? EDynamicGlobalIlluminationMethod::Lumen : EDynamicGlobalIlluminationMethod::ScreenSpace);
    SET_PP(ReflectionMethod, LumenReflections ? EReflectionMethod::Lumen : EReflectionMethod::ScreenSpace);
    SET_PP(LumenSceneLightingQuality, Ultra ? 4.f : 1.f);
    SET_PP(LumenSceneLightingUpdateSpeed, Ultra ? 2.5f : 1.f);
    SET_PP(LumenFinalGatherLightingUpdateSpeed, High ? 2.f : 1.f);
    SET_PP(LumenFrontLayerTranslucencyReflections, LumenReflections && Ultra);
    SET_PP(LumenDiffuseColorBoost, 1.09f);
    SET_PP(LumenSkylightLeaking, Room==2 ? .18f : .26f);
    SET_PP(LumenFullSkylightLeakingDistance, 32.f);
    SET_PP(LumenSceneDetail, Ultra ? 3.f : 1.f);
    SET_PP(LumenFinalGatherQuality, Ultra ? 4.f : 1.f);
    SET_PP(LumenReflectionQuality, Ultra ? 4.f : 1.f);
    SET_PP(LumenMaxReflectionBounces, Ultra ? 3 : 1);
    SET_PP(AutoExposureMinBrightness, -1.5f);
    SET_PP(AutoExposureMaxBrightness, 4.f);
    // Windowed rooms and tungsten fixtures need different exposure limits.
    static constexpr float Bias[] = {-.23f, -.19f, -.94f, .08f, -.42f, -.87f, -.34f};
    SET_PP(AutoExposureBias, Bias[Room]);
    SET_PP(AutoExposureSpeedUp, 2.2f);
    SET_PP(AutoExposureSpeedDown, 1.35f);
    SET_PP(LocalExposureHighlightContrastScale, .72f);
    SET_PP(LocalExposureShadowContrastScale, .72f);
    SET_PP(FilmToe, .49f);
    SET_PP(FilmSlope, .886f);
    SET_PP(FilmShoulder, .32f);
    SET_PP(ColorContrast, FVector4(1.,1.,1., Room==6 ? 1.01 : 1.035));
    SET_PP(LocalExposureDetailStrength, 1.15f);
    SET_PP(BloomIntensity, Room==6 ? .34f : .19f);
    SET_PP(BloomThreshold, 1.25f);
    SET_PP(VignetteIntensity, .31f + .3f * FMath::Clamp(Hurt,0.f,1.f));
    // Pause and photo mode also have a zero clock. Keep all high-contrast
    // silhouettes registered, even in slow motion. Only shift the colour.
    SET_PP(SceneFringeIntensity, 0.f);
    const float Slow = Speed > 0.f && Speed < .75f ? 1.f : 0.f;
    SET_PP(SceneColorTint, FLinearColor(1.f-.055f*Slow,1.f-Hurt*.35f,1.f+.044f*Slow-Hurt*.39f));
    // Give each room a separate shadow stock. Cool daylight and tungsten
    // practicals can coexist without tinting the whites of every fixture.
    static const FVector4 Shadows[] = {
        FVector4{.87, 1.01, 1.14, 1.04}, FVector4{.94, .99, 1.07, 1.}, FVector4{.78, 1.04, 1.18, 1.},
        FVector4{.93, 1., 1.08, 1.}, FVector4{.92, 1.02, .99, 1.}, FVector4{.86, .98, 1.15, 1.}, FVector4{.92, .91, 1.12, 1.}
    };
    SET_PP(ColorSaturation, FVector4(1.,1.,1., Room==0 ? .87 : Room==5 ? .85 : .97));
    SET_PP(ColorGainShadows, Shadows[Room]);
    SET_PP(ColorGainHighlights, FVector4(1.02,1.008, Room==5 ? 1.065 : .986,1.));
    SET_PP(PathTracingSamplesPerPixel, 512);
    SET_PP(PathTracingMaxBounces, 12);
#undef SET_PP
}
