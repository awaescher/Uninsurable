#pragma once

#include "CoreMinimal.h"
#include "Engine/Font.h"
#include "UObject/StrongObjectPtr.h"

class AHUD;
class FSceneReader;
class UCanvas;

// Canvas and Slate use different units under Windows display scaling.
// Fit the same logical menu in either coordinate system, including the gutters.
struct FMenuLayout
{
    const double Scale;
    const FVector2D Shift;

    explicit FMenuLayout(FVector2D Size)
        : Scale(FMath::Min(Size.X / 1600., Size.Y / 900.))
        , Shift((Size - FVector2D(1600., 900.) * Scale) * .5)
    {}
};

// The game owns localization, alignment and hit testing. Keep its painter's
// order so dynamic markers layer exactly as they do on the shared menu.
class FSceneHUD
{
public:
    void Reset();
    void SetOverlay(bool bMenu, bool bSubpage);
    bool Read(uint8 Op, FSceneReader& Reader);
    void Draw(AHUD* HUD, UCanvas* Canvas);

private:
    struct FCommand
    {
        uint8 Op;
        FVector2D Position;
        FVector2D Extent = FVector2D::ZeroVector;
        FLinearColor Color;
        float Size = 0.f;
        float Width = 0.f;
        bool bBold = false;
        FString Text;
    };

    TArray<FCommand> Commands;
    TStrongObjectPtr<UFont> Font;
    bool bShowMenu = false;
    bool bDimScene = false;

    void PrepareFont();
    void DrawOverlay(UCanvas* Canvas, FVector2D Screen, double Left, double Width) const;
};
