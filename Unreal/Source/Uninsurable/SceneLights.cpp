#include "SceneLights.h"
#include "SceneReader.h"
#include "Camera/CameraComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/SpotLightComponent.h"
#include "Components/SkyLightComponent.h"
#include "Engine/TextureCube.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "GameFramework/Actor.h"
#include "Materials/MaterialInterface.h"

FSceneLights::FSceneLights(AActor* InOwner) : Owner(InOwner)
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
    const uint8 Window = Flags >> 1;
    const float Specular = Reader.F32(), Scattering = Reader.F32();
    if (!Reader.Good() || Type>2 || Window>2 || Active.Num()>=4096) return false;

    Active.Add(Id);
    ULightComponent*& Light = Sources.FindOrAdd(Id);
    const bool IsNew = !Light;
    if (IsNew)
    {
        if (Type == 2) Light = NewObject<UDirectionalLightComponent>(Owner);
        else if (Type == 1) Light = NewObject<USpotLightComponent>(Owner);
        else Light = NewObject<UPointLightComponent>(Owner);
        Light->SetMobility(EComponentMobility::Movable);
        Light->SetupAttachment(Owner->GetRootComponent());
        if (auto* Local = Cast<ULocalLightComponent>(Light))
            Local->SetIntensityUnits(ELightUnits::Candelas);
        if (Window && Type == 1)
        {
            const TCHAR* Mask = Window == 1 ? TEXT("/Game/Surfaces/M_Mullions.M_Mullions")
                                            : TEXT("/Game/Surfaces/M_Louvers.M_Louvers");
            if (auto* Aperture = LoadObject<UMaterialInterface>(nullptr, Mask))
                Light->SetLightFunctionMaterial(Aperture);
        }
    }
    Light->SetWorldLocationAndRotation(Pose.GetLocation(), Pose.GetRotation());
    Light->SetLightColor(Color);
    Light->SetCastShadows(Shadow);
    // Secondary fills have a tiny source radius. Let the luminous fixtures
    // show up in the polished stone without painting a second white disc.
    Light->SetSpecularScale(Type == 0 ? FMath::Clamp(Specular, 0.f, 1.f)
                                    : FMath::Sqrt(FMath::Clamp(Specular, 0.f, 1.f)));
    Light->SetVolumetricScatteringIntensity(FMath::Clamp(Scattering, 0.f, 2.f));
    Light->SetIndirectLightingIntensity(Shadow ? 1.28f : 1.f);
    Light->SetIntensity(Power*(Type==2 ? 3.f : Window ? 18.f : Type==1 ? 14.f : 12.f));
    if (auto* Bulb = Cast<UPointLightComponent>(Light))
    {
        Bulb->SetAttenuationRadius(FMath::Max(1.f,Range));
        Bulb->SetSourceRadius(FMath::Clamp(Radius, 3.f, 44.f));
        Bulb->SetSoftSourceRadius(Type == 0 && Specular < .1f ? 18.f : 0.f);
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
            It.Value()->DestroyComponent();
            It.RemoveCurrent();
        }
    }
    Active.Reset();
}

void FSceneLights::Grade(UCameraComponent* Camera, uint8 Room, uint8 Quality, uint8 Indirect, float Hurt, float Speed)
{
    FPostProcessSettings& Settings = Camera->PostProcessSettings;
    const bool High = Quality >= 2, Ultra = Quality == 3;
    const bool Lumen = Indirect != 1 && (High || Indirect >= 2);
    // Keep material colours consistent across the seven sets, including very
    // bright emitters, without letting one short flash close the iris.
#define SET_PP(Field, Value) Settings.bOverride_##Field = true; Settings.Field = Value
    SET_PP(DynamicGlobalIlluminationMethod, Lumen ? EDynamicGlobalIlluminationMethod::Lumen : EDynamicGlobalIlluminationMethod::ScreenSpace);
    SET_PP(ReflectionMethod, Lumen ? EReflectionMethod::Lumen : EReflectionMethod::ScreenSpace);
    SET_PP(LumenSceneLightingQuality, Ultra ? 4.f : 1.f);
    SET_PP(LumenDiffuseColorBoost, 1.18f);
    SET_PP(LumenSkylightLeaking, .38f);
    SET_PP(LumenFullSkylightLeakingDistance, 32.f);
    SET_PP(LumenSceneDetail, Ultra ? 3.f : 1.f);
    SET_PP(LumenFinalGatherQuality, Ultra ? 4.f : 1.f);
    SET_PP(LumenReflectionQuality, Ultra ? 4.f : 1.f);
    SET_PP(LumenMaxReflectionBounces, Ultra ? 3 : 1);
    SET_PP(AutoExposureMinBrightness, -1.5f);
    SET_PP(AutoExposureMaxBrightness, 4.f);
    // Windowed rooms and tungsten fixtures need different exposure limits.
    static constexpr float Bias[] = {-.38f, -.21f, -.83f, .05f, -.51f, -.92f, -.41f};
    SET_PP(AutoExposureBias, Bias[Room]);
    SET_PP(AutoExposureSpeedUp, 2.2f);
    SET_PP(AutoExposureSpeedDown, 1.35f);
    SET_PP(LocalExposureHighlightContrastScale, .72f);
    SET_PP(LocalExposureShadowContrastScale, .72f);
    SET_PP(FilmToe, .48f);
    SET_PP(LocalExposureDetailStrength, 1.07f);
    SET_PP(BloomIntensity, .24f);
    SET_PP(BloomThreshold, 1.25f);
    SET_PP(VignetteIntensity, .31f + .3f * FMath::Clamp(Hurt,0.f,1.f));
    // Pause and photo mode also have a zero clock. Keep all high-contrast
    // silhouettes registered, even in slow motion. Only shift the colour.
    SET_PP(SceneFringeIntensity, 0.f);
    const float Slow = Speed > 0.f && Speed < .75f ? 1.f : 0.f;
    SET_PP(SceneColorTint, FLinearColor(1.f-.055f*Slow,1.f-Hurt*.35f,1.f+.044f*Slow-Hurt*.39f));
    SET_PP(ColorSaturation, FVector4(1.,1.,1., Room==0 ? .91 : .96));
    SET_PP(ColorGainShadows, FVector4(.965,1.005,1.045,1.));
    SET_PP(ColorGainHighlights, FVector4(1.015,1.,.985,1.));
    SET_PP(PathTracingSamplesPerPixel, 512);
    SET_PP(PathTracingMaxBounces, 12);
#undef SET_PP
}
