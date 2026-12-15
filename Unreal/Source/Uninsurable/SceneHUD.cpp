#include "SceneHUD.h"

#include "SceneReader.h"

#include "CanvasItem.h"
#include "Engine/Canvas.h"
#include "Fonts/FontMeasure.h"
#include "Framework/Application/SlateApplication.h"
#include "GameFramework/HUD.h"
#include "GlobalRenderResources.h"
#include "Misc/Paths.h"
#include "Rendering/SlateRenderer.h"
#include "Styling/CoreStyle.h"

void FSceneHUD::Reset()
{
    Commands.Reset();
}

void FSceneHUD::SetOverlay(bool bMenu, bool bSubpage)
{
    bShowMenu = bMenu;
    bDimScene = bSubpage;
}

bool FSceneHUD::Read(uint8 Op, FSceneReader& R)
{
    if (Op < 30 || Op > 32 || Commands.Num() >= 16384) return false;
    FCommand Cmd;
    Cmd.Op = Op;
    Cmd.Position = FVector2D{R.F32(), R.F32()};
    const uint32 RGBA = R.U32();
    Cmd.Color = FLinearColor::FromSRGBColor(FColor(RGBA >> 24, RGBA >> 16, RGBA >> 8, RGBA));
    if (Op == 30)
    {
        Cmd.Size = R.F32();
        Cmd.Width = R.F32();
        Cmd.bBold = R.U8() != 0;
        Cmd.Text = R.Str();
        if (Cmd.Size <= 0.f || Cmd.Size > 512.f || Cmd.Text.Len() > 8192) return false;
    }
    else
    {
        Cmd.Extent = FVector2D{R.F32(), R.F32()};
        if (Op == 32) Cmd.Size = R.F32();
    }
    if (!R.Good()) return false;
    Commands.Add(MoveTemp(Cmd));
    return true;
}

void FSceneHUD::PrepareFont()
{
    if (Font.IsValid()) return;

    // Canvas needs a concrete runtime UFont even for the Slate overload.
    // Use real bold faces and the same CJK/symbol subset as the simulation.
    Font.Reset(NewObject<UFont>(GetTransientPackage(), NAME_None, RF_Transient));
    Font->FontCacheType = EFontCacheType::Runtime;
    FCompositeFont& Family = Font->GetMutableInternalCompositeFont();
    Family.DefaultTypeface = FCoreStyle::GetDefaultFont()->DefaultTypeface;
    const FString Path = FPaths::ProjectContentDir() / TEXT("Simulation/UninsurableUI.otf");
    if (FPaths::FileExists(Path))
    {
        Family.FallbackTypeface.Typeface = FTypeface(TEXT("Regular"), Path,
            EFontHinting::Default, EFontLoadingPolicy::LazyLoad);
    }
    else
    {
        UE_LOG(LogTemp, Warning, TEXT("Missing staged HUD font at %s"), *Path);
    }
}

void FSceneHUD::DrawOverlay(UCanvas* Canvas, FVector2D Screen, double Left, double Width) const
{
    // Match the horizontal wash in lens.gdshader, extending to both sides
    // of the viewport when the menu is centered on an ultrawide display.
    constexpr int32 Steps = 16;
    TArray<FCanvasUVTri> Triangles;
    Triangles.Reserve(Steps * 2);
    auto Shade = [this, Left, Width](double X)
    {
        const float U = float((X - Left) / Width);
        const float Wash = .06f + .899f * (1.f - FMath::SmoothStep(.17f, .61f, U));
        return FLinearColor(.006f, .014f, .017f, FMath::Min(.985f, Wash + (bDimScene ? .56f : 0.f)));
    };
    for (int32 I = 0; I < Steps; ++I)
    {
        const double X0 = Screen.X * I / Steps;
        const double X1 = Screen.X * (I + 1) / Steps;
        FCanvasUVTri& A = Triangles.AddDefaulted_GetRef();
        FCanvasUVTri& B = Triangles.AddDefaulted_GetRef();
        A.V0_Pos = FVector2D(X0, 0);
        A.V1_Pos = B.V0_Pos = FVector2D(X1, 0);
        A.V2_Pos = B.V2_Pos = FVector2D(X0, Screen.Y);
        B.V1_Pos = FVector2D(X1, Screen.Y);
        A.V0_Color = A.V2_Color = B.V2_Color = Shade(X0);
        A.V1_Color = B.V0_Color = B.V1_Color = Shade(X1);
    }
    FCanvasTriangleItem Wash(Triangles, GWhiteTexture);
    Wash.BlendMode = SE_BLEND_Translucent;
    Canvas->DrawItem(Wash);
}

void FSceneHUD::Draw(AHUD* HUD, UCanvas* Canvas)
{
    if (!HUD || !Canvas || !Canvas->Canvas || Commands.IsEmpty() || !FSlateApplication::IsInitialized()) return;
    const float DPI = FMath::Max(.01f, Canvas->GetDPIScale());
    const FVector2D Screen = FVector2D(Canvas->SizeX, Canvas->SizeY) / DPI;
    const double Scale = FMath::Min(Screen.X / 1600., Screen.Y / 900.);
    if (Scale <= 0.) return;
    const FVector2D Shift = (Screen - FVector2D(1600., 900.) * Scale) * .5;
    if (bShowMenu) DrawOverlay(Canvas, Screen, Shift.X, 1600. * Scale);

    PrepareFont();
    const auto Measure = FSlateApplication::Get().GetRenderer()->GetFontMeasureService();
    for (const FCommand& Cmd : Commands)
    {
        const FVector2D Pos = Shift + Cmd.Position * Scale;
        if (Cmd.Op == 31)
        {
            HUD->DrawRect(Cmd.Color, Pos.X, Pos.Y, Cmd.Extent.X * Scale, Cmd.Extent.Y * Scale);
        }
        else if (Cmd.Op == 32)
        {
            const FVector2D End = Shift + Cmd.Extent * Scale;
            const double Width = FMath::Max(1. / DPI, Cmd.Size * Scale);
            // Axis-aligned translucent dividers must preserve source alpha.
            if (Pos.Y == End.Y)
                HUD->DrawRect(Cmd.Color, FMath::Min(Pos.X, End.X), Pos.Y - Width * .5, FMath::Abs(End.X - Pos.X), Width);
            else if (Pos.X == End.X)
                HUD->DrawRect(Cmd.Color, Pos.X - Width * .5, FMath::Min(Pos.Y, End.Y), Width, FMath::Abs(End.Y - Pos.Y));
            else
                HUD->DrawLine(Pos.X, Pos.Y, End.X, End.Y, Cmd.Color, Width);
        }
        else if (!Cmd.Text.IsEmpty())
        {
            const FName Face(Cmd.bBold ? (Cmd.Size >= 50.f ? TEXT("Black") : TEXT("Bold")) : TEXT("Regular"));
            const float Points = FMath::Clamp(float(Cmd.Size * Scale * .75), 1.f, 256.f);
            const FSlateFontInfo Info(Font.Get(), Points, Face);
            // Godot sends a left baseline and the measured text width after
            // translation and fitting. Preserve both even with different fonts.
            const float Ascent = Measure->GetMaxCharacterHeight(Info, DPI) + Measure->GetBaseline(Info, DPI);
            const double Width = Measure->Measure(FStringView(Cmd.Text), Info, DPI).X;
            const FVector2D TopLeft(FMath::RoundToDouble(Pos.X * DPI) / DPI,
                FMath::RoundToDouble(Pos.Y * DPI - Ascent) / DPI);
            FCanvasTextItem Item(TopLeft, FText::AsCultureInvariant(Cmd.Text), Info, Cmd.Color);
            if (Cmd.Width > 0 && Width > 0) Item.Scale.X = Cmd.Width * Scale * DPI / Width;
            // Floating prompts also cross bright windows and luminous panels.
            if (!bShowMenu)
            {
                const double Offset = FMath::Max(1. / DPI, Scale);
                Item.EnableShadow(FLinearColor(.004f, .009f, .01f), FVector2D(Offset, Offset));
            }
            Canvas->DrawItem(Item);
        }
    }
}
