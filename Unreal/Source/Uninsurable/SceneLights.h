#pragma once
#include "CoreMinimal.h"

class AActor;
class FSceneReader;
class ULightComponent;
class USkyLightComponent;
class UExponentialHeightFogComponent;
class UCameraComponent;

class FSceneLights
{
public:
    explicit FSceneLights(AActor* InOwner);
    ~FSceneLights();
    bool Read(FSceneReader& Reader);
    bool Environment(FSceneReader& Reader);
    void FinishFrame();
    static void Grade(UCameraComponent* Camera, uint8 Room, uint8 Quality, uint8 Indirect, float Hurt, float Speed);

private:
    AActor* Owner;
    USkyLightComponent* Sky;
    UExponentialHeightFogComponent* Fog;
    TMap<uint32, ULightComponent*> Sources;
    TSet<uint32> Active;
};
