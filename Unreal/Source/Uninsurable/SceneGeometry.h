#pragma once

#include "CoreMinimal.h"

class AActor;
class USceneComponent;
class FSceneReader;

// One render mirror per simulation session. Destroy on the game thread before
// replacing the room so a reused source ID cannot point to an old component.
class FSceneGeometry
{
public:
    FSceneGeometry(AActor* Owner, USceneComponent* ViewRoot);
    ~FSceneGeometry();

    void Animate(float Clock);
    bool UpdateSprays(float Seconds, bool Received, FSceneReader* Reference = nullptr);
    bool Motion(FSceneReader& Reader, float& SimulationTime);
    bool Read(uint8 Op, FSceneReader& Reader);

private:
    struct FImpl;
    TUniquePtr<FImpl> Implementation;
};
