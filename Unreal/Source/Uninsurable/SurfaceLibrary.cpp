#include "SurfaceLibrary.h"

#include "Materials/Material.h"
#include "Materials/MaterialInstanceDynamic.h"

namespace
{
    // Match the material families authored by Tools/materials.py. Rigid PBR
    // surfaces share generated parents while particles keep separate blend modes.
    FName SurfaceFamily(const FString& Key, FLinearColor& Base, float& Roughness, float& Metallic, uint32 Flags)
    {
        if (Key == TEXT("nappa")) return TEXT("Nappa");
        if (Key == TEXT("tailoring")) return TEXT("Tailoring");
        if (Key == TEXT("enamel")) return TEXT("Enamel");
        if (Key == TEXT("oiled")) return TEXT("Oiled");
        if (Key == TEXT("portraits") || Key == TEXT("skin")) return TEXT("Character");
        if (Key == TEXT("water") || Key == TEXT("bath_water") || Key == TEXT("bath_sheet")) return TEXT("Water");
        if (Key == TEXT("mark")) return TEXT("Mark");
        if (Key == TEXT("red_mark")) return TEXT("Blood");
        if (Key == TEXT("dust_sprite")) return TEXT("Dust");
        if (Key == TEXT("disco")) return TEXT("Disco");
        if (Key == TEXT("display")) return TEXT("Stage");
        if (Key == TEXT("pane") && Metallic > .9f)
        {
            // Neon uses the same slot as detachable window panes elsewhere.
            Base = FLinearColor(.62f, .67f, .84f, 1.f);
            Roughness = .068f;
            return TEXT("Finish");
        }
        if (Key == TEXT("pane") || Key == TEXT("studio_pane"))
        {
            Base = Key == TEXT("studio_pane") ? FLinearColor(.113f,.24f,.286f,.066f)
                                               : FLinearColor(.085f,.35f,.32f,.145f);
            return TEXT("Pane");
        }
        if (Key == TEXT("glass") || Key == TEXT("crystal"))
        {
            Roughness = .055f;
            Metallic = .03f;
            return TEXT("Glass");
        }
        if (Key == TEXT("frost") || Key == TEXT("opal") || Key == TEXT("window"))
            return TEXT("Diffuser");
        if (Key == TEXT("spines")) return TEXT("Bindings");
        if (Key == TEXT("black_3")) return TEXT("Office");
        if (Key == TEXT("black_4")) return TEXT("Garden");
        if (Key == TEXT("black_5")) return TEXT("Archive");
        if (Key == TEXT("black_6")) return TEXT("Club");
        if (Key == TEXT("black_2"))
        {
            Base = FLinearColor(.45f, .385f, .295f, 1.f);
            Roughness = .39f;
            Metallic = .06f;
            return TEXT("Bath");
        }
        if (Key == TEXT("black") || Key == TEXT("black_1") || Key == TEXT("marble") || Key == TEXT("onyx"))
        {
            if (Roughness > .45f) return TEXT("Bath");
            if (Key == TEXT("black")) return TEXT("Lobby");
            return TEXT("Nero");
        }
        if (Key == TEXT("travertine") || Key == TEXT("soffit") || Key == TEXT("ring_base") || Key == TEXT("ring_cap")) return TEXT("Bath");
        if (Key == TEXT("granite") || Key == TEXT("grey")) return TEXT("Granite");
        if (Key == TEXT("limestone") || Key == TEXT("paperwall") || Key == TEXT("night") || Key == TEXT("clay") || Key == TEXT("sand")) return TEXT("Stone");
        if (Key == TEXT("concrete") || Key == TEXT("concrete_side")) return TEXT("Aggregate");
        if (Key == TEXT("rubble") || Key == TEXT("gravel")) return TEXT("Gravel");
        if (Key == TEXT("painted_metal")) return TEXT("PaintedMetal");
        if (Key == TEXT("bent")) return TEXT("Bent");
        if (Key == TEXT("wood") || Key == TEXT("walnut") || Key == TEXT("ash") || Key == TEXT("veneer") || Key == TEXT("bark"))
        {
            // The procedural joinery and teak shaders have no albedo uniform.
            if (Base.Equals(FLinearColor::White))
                Base = Key == TEXT("bark") ? FLinearColor(.078f,.044f,.028f) : FLinearColor(.182f,.061f,.023f);
            return TEXT("Oak");
        }
        if (Key == TEXT("flax") || Key == TEXT("satin") || Key == TEXT("felt") || Key == TEXT("petrol") || Key == TEXT("folio_fabric")) return TEXT("Wool");
        if (Key == TEXT("leather") || Key == TEXT("cushion") || Key == TEXT("backrest") || Key == TEXT("glove")) return TEXT("Leather");
        if (Key == TEXT("frond") || Key == TEXT("leaf") || Key == TEXT("fern") || Key == TEXT("reeds")
            || Key == TEXT("folio_leaf") || Key == TEXT("folio_reeds") || Key == TEXT("cutleaf")) return TEXT("Foliage");
        if (Key == TEXT("screen")) return TEXT("Display");
        if ((Flags & 4u) != 0) return TEXT("Glow");
        if ((Flags & 2u) != 0 || Base.A < .999f) return TEXT("Glass");
        if (Metallic > .45f || Key == TEXT("bronze") || Key == TEXT("steel") || Key == TEXT("slate") || Key == TEXT("smoked")) return TEXT("Alloy");
        return TEXT("Finish");
    }
}

FSurfaceLibrary::FSurfaceLibrary()
{
    // Register the shared hit shaders with the initial room. Loading these
    // parents on the first break can stall Metal while it links a new RT pipeline.
    for (const TCHAR* Name : {TEXT("PaintedMetal"), TEXT("Gravel"), TEXT("Dust"),
                              TEXT("Bent"), TEXT("Mark"), TEXT("Blood"),
                              TEXT("Nappa"), TEXT("Tailoring"), TEXT("Enamel"), TEXT("Oiled")})
        LoadParent(FName(Name));
}

UMaterialInterface* FSurfaceLibrary::LoadParent(FName Family)
{
    check(IsInGameThread());
    if (!Templates.Contains(Family))
    {
        const FString Path = FString::Printf(TEXT("/Game/Surfaces/M_%s.M_%s"), *Family.ToString(), *Family.ToString());
        UMaterialInterface* Loaded = LoadObject<UMaterialInterface>(nullptr, *Path, nullptr, LOAD_NoWarn);
        if (!Loaded)
        {
            UE_LOG(LogTemp, Warning, TEXT("Missing %s. Run Unreal/Tools/materials.py before cooking."), *Path);
            Loaded = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
        }
        Templates.Add(Family, TStrongObjectPtr<UMaterialInterface>(Loaded));
    }
    return Templates.FindChecked(Family).Get();
}

UMaterialInterface* FSurfaceLibrary::Resolve(const FString& Key, FLinearColor Base, float Roughness,
    float Metallic, float Emission, uint32 Flags)
{
    check(IsInGameThread());
    const FName Family = SurfaceFamily(Key, Base, Roughness, Metallic, Flags);
    Emission = FMath::Max((Flags & 4u) ? 1.f : 0.f, Emission);
    const FString Id = FString::Printf(TEXT("%s/%08x/%g/%g/%g"), *Family.ToString(),
        Base.ToFColorSRGB().ToPackedRGBA(), Roughness, Metallic, Emission);
    if (const auto* Found = Instances.Find(Id)) return Found->Get();

    UMaterialInterface* Parent = LoadParent(Family);
    if (!Parent) return UMaterial::GetDefaultMaterial(MD_Surface);
    auto* Surface = UMaterialInstanceDynamic::Create(Parent, GetTransientPackage());
    Surface->SetVectorParameterValue(TEXT("Color"), Base);
    Surface->SetVectorParameterValue(TEXT("Finish"), FLinearColor(
        FMath::Clamp(Roughness, .03f, 1.f), FMath::Clamp(Metallic, 0.f, 1.f),
        Emission, Base.A));
    if (Instances.Num() >= 2048) Instances.Reset();
    if (Family == TEXT("Water") || Family == TEXT("Display") || Family == TEXT("Club") ||
        Family == TEXT("Stage") || Family == TEXT("Disco"))
        Moving.Add(FMovingSurface{Surface, Family == TEXT("Water")});
    Instances.Add(Id, TStrongObjectPtr<UMaterialInterface>(Surface));
    return Surface;
}

void FSurfaceLibrary::UpdateMotion(float Clock, FLinearColor Flow, TConstArrayView<FLinearColor> Waves)
{
    for (int32 Idx = Moving.Num()-1; Idx >= 0; --Idx)
    {
        auto* MID = Moving[Idx].Material.Get();
        if (!MID)
        {
            Moving.RemoveAtSwap(Idx);
            continue;
        }
        MID->SetScalarParameterValue(TEXT("SimTime"), Clock);
        if (!Moving[Idx].Water) continue;
        MID->SetVectorParameterValue(TEXT("Flows"), Flow);
        MID->SetScalarParameterValue(TEXT("WaveCount"), Waves.Num());
        for (int32 i = 0; i < Waves.Num(); ++i)
        {
            const FName Param(*FString::Printf(TEXT("Wave%d"), i));
            MID->SetVectorParameterValue(Param, Waves[i]);
        }
    }
}
