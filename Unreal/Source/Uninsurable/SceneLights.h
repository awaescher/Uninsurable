#pragma once
#include "CoreMinimal.h"

class AActor;
class FSceneReader;
class ULightComponent;
class USkyLightComponent;
class UExponentialHeightFogComponent;
class UCameraComponent;
class USceneComponent;

class FSceneLights
{
public:
    FSceneLights(AActor* InOwner, USceneComponent* InViewRoot);
    ~FSceneLights();
    bool Read(FSceneReader& Reader);
    bool Environment(FSceneReader& Reader);
    void FinishFrame();
    float SimulationTime = 0.f;
    static void Grade(UCameraComponent* Camera, uint8 Room, uint8 Quality, bool Lumen, bool LumenReflections, float Hurt, float Speed);

private:
    AActor* Owner;
    USceneComponent* ViewRoot;
    USkyLightComponent* Sky;
    UExponentialHeightFogComponent* Fog;
    TMap<uint32, ULightComponent*> Sources;
    TMap<uint32, TWeakObjectPtr<class UMaterialInstanceDynamic>> Caustics;
    TSet<uint32> Active;
};
