#include "SceneLights.h"
#include "SceneReader.h"
#include "Camera/CameraComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/SpotLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "GameFramework/Actor.h"

FSceneLights::FSceneLights(AActor* InOwner) : Owner(InOwner)
{
    auto* Fog = NewObject<UExponentialHeightFogComponent>(Owner);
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

bool FSceneLights::Read(FSceneReader& Reader)
{
    const uint32 Id = Reader.U32();
    const uint8 Type = Reader.U8();
    const FTransform Pose = Reader.Transform();
    const uint32 C = Reader.U32();
    const FLinearColor Color = FLinearColor::FromSRGBColor(FColor(C>>24,C>>16,C>>8,C));
    const float Power = Reader.F32(), Range = Reader.F32()*100.f, Angle = Reader.F32();
    const float Radius = Reader.F32()*100.f;
    const bool Shadow = Reader.U8()!=0;
    if (!Reader.Good() || Type>2 || Active.Num()>=4096) return false;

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
        Light->SetVolumetricScatteringIntensity(Type==1 ? .35f : .07f);
    }
    Light->SetWorldLocationAndRotation(Pose.GetLocation(), Pose.GetRotation());
    Light->SetLightColor(Color);
    Light->SetCastShadows(Shadow);
    Light->SetIntensity(Power*(Type==2 ? 3.f : 14.f));
    if (auto* Bulb = Cast<UPointLightComponent>(Light))
    {
        Bulb->SetAttenuationRadius(FMath::Max(1.f,Range));
        Bulb->SetSourceRadius(FMath::Clamp(Radius, 3.f, 44.f));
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
    SET_PP(LumenSceneDetail, Ultra ? 3.f : 1.f);
    SET_PP(LumenFinalGatherQuality, Ultra ? 4.f : 1.f);
    SET_PP(LumenReflectionQuality, Ultra ? 4.f : 1.f);
    SET_PP(LumenMaxReflectionBounces, Ultra ? 3 : 1);
    SET_PP(AutoExposureMinBrightness, -1.5f);
    SET_PP(AutoExposureMaxBrightness, 4.f);
    // Windowed rooms and tungsten fixtures need different exposure limits.
    static constexpr float Bias[] = {-.24f, -.21f, -.83f, .05f, -.51f, -.92f, -.41f};
    SET_PP(AutoExposureBias, Bias[Room]);
    SET_PP(BloomIntensity, .33f);
    SET_PP(VignetteIntensity, .31f + .3f * FMath::Clamp(Hurt,0.f,1.f));
    SET_PP(SceneFringeIntensity, Speed < .75f ? .7f : 0.f);
    SET_PP(SceneColorTint, FLinearColor(1.f,1.f-Hurt*.35f,1.f-Hurt*.39f));
    SET_PP(PathTracingSamplesPerPixel, 512);
    SET_PP(PathTracingMaxBounces, 12);
#undef SET_PP
}
