#pragma once

#include "CoreMinimal.h"
#include "Materials/MaterialInterface.h"
#include "UObject/StrongObjectPtr.h"

// Game-thread cache. Components keep their own references when an entry ages out.
class FSurfaceLibrary
{
public:
    FSurfaceLibrary();
    UMaterialInterface* Resolve(const FString& Key, FLinearColor Base, float Roughness,
        float Metallic, float Emission, uint32 Flags);

    void UpdateMotion(float Clock, FLinearColor Flow, TConstArrayView<FLinearColor> Waves);

private:
    struct FMovingSurface
    {
        TWeakObjectPtr<class UMaterialInstanceDynamic> Material;
        bool Water;
    };
    TArray<FMovingSurface> Moving;
    UMaterialInterface* LoadParent(FName Family);
    TMap<FName, TStrongObjectPtr<UMaterialInterface>> Templates;
    TMap<FString, TStrongObjectPtr<UMaterialInterface>> Instances;
};
