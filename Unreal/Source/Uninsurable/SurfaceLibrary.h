#pragma once

#include "CoreMinimal.h"
#include "Materials/MaterialInterface.h"
#include "UObject/StrongObjectPtr.h"

// Game-thread cache. Components keep their own references when an entry ages out.
class FSurfaceLibrary
{
public:
    UMaterialInterface* Resolve(const FString& Key, FLinearColor Base, float Roughness,
        float Metallic, float Emission, uint32 Flags);

private:
    TMap<FName, TStrongObjectPtr<UMaterialInterface>> Templates;
    TMap<FString, TStrongObjectPtr<UMaterialInterface>> Instances;
};
