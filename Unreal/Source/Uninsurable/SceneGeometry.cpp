#include "SceneGeometry.h"

#include "SceneReader.h"
#include "SceneSlivers.h"
#include "SurfaceLibrary.h"

#include "Async/ParallelFor.h"
#include "Components/DecalComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "GameFramework/Actor.h"
#include "MaterialDomain.h"
#include "Materials/Material.h"
#include "MeshDescription.h"
#include "ProceduralMeshComponent.h"
#include "StaticMeshAttributes.h"
#include "UObject/StrongObjectPtr.h"

namespace UninsurableGeometry
{
    enum EAttributes : uint32
    {
        Normal = 1, UV = 2, Color = 4, Skin = 8, DetailUV = 16
    };

    enum EDrawFlags : uint32
    {
        FirstPerson = 1, Transparent = 2, NoShadow = 16, StoneOrigin = 32, ShadowOnly = 64
    };

    // Conjugate the Godot basis directly for ISM buffers and skin palettes.
    // These can retain the complete affine matrix, including shear and
    // collapsed axes which are lost on a round trip through FTransform.
    static FMatrix ReadAffine(FSceneReader& R)
    {
        const FVector X = FSceneReader::Direction(R.Vec());
        const FVector Y = FSceneReader::Direction(R.Vec());
        const FVector Z = FSceneReader::Direction(R.Vec());
        return FMatrix(-Z, X, Y, FSceneReader::Point(R.Vec()));
    }

    struct FInfluences
    {
        uint32 Bone[4];
        float Weight[4];
        int32 Count;
    };

    // The stream carries one definition per source surface. Instancing and
    // animation both refer back to this same immutable bind geometry.
    struct FSurface
    {
        TArray<FVector> Positions;
        TArray<FVector> Normals;
        TArray<FVector2D> TexCoords;
        TArray<FVector2D> DetailCoords;
        TArray<FColor> Colors;
        TArray<FProcMeshTangent> Tangents;
        TArray<int32> Indices;
        TArray<FInfluences> Influences;
        uint32 PaletteSize = 0;
        TStrongObjectPtr<UStaticMesh> StaticMesh;

        bool Decode(FSceneReader& R);
        void MakeBasis(bool bHasNormals);
        UStaticMesh* GetStaticMesh();
    };

    bool FSurface::Decode(FSceneReader& R)
    {
        const uint32 Vertices = R.U32();
        const uint32 IndicesSent = R.U32();
        const uint32 Attr = R.U32();
        const uint32 Corners = IndicesSent ? IndicesSent : Vertices;
        const uint32 Stride = 3 + ((Attr & Normal) ? 3 : 0) + ((Attr & UV) ? 2 : 0)
            + ((Attr & DetailUV) ? 2 : 0) + ((Attr & Color) ? 4 : 0) + ((Attr & Skin) ? 8 : 0);
        if (!R.Good() || (Attr & ~31u) || Vertices < 3 || Vertices > 1000000 ||
            Corners < 3 || Corners % 3 || Corners > 6000000 ||
            R.Remaining() < int32((Stride * Vertices + IndicesSent) * 4))
        {
            return false;
        }

        Positions.SetNumUninitialized(Vertices);
        for (FVector& P : Positions) P = FSceneReader::Point(R.Vec());

        Normals.SetNumZeroed(Vertices);
        if (Attr & Normal)
        {
            for (FVector& N : Normals) N = FSceneReader::Direction(R.Vec());
        }
        TexCoords.SetNumZeroed(Vertices);
        if (Attr & UV)
        {
            for (FVector2D& ST : TexCoords) ST = FVector2D{R.F32(), R.F32()};
        }
        if (Attr & DetailUV)
        {
            DetailCoords.SetNumUninitialized(Vertices);
            for (FVector2D& ST : DetailCoords) ST = FVector2D{R.F32(), R.F32()};
        }
        if (Attr & Color)
        {
            Colors.Reserve(Vertices);
            for (uint32 I = 0; I < Vertices; ++I)
            {
                const FLinearColor C{R.F32(), R.F32(), R.F32(), R.F32()};
                Colors.Add(C.ToFColor(false));
            }
        }
        if (Attr & Skin)
        {
            Influences.SetNumUninitialized(Vertices);
            for (FInfluences& V : Influences)
            {
                for (uint32& Bone : V.Bone) Bone = R.U32();
            }
            for (FInfluences& V : Influences)
            {
                float Total = 0;
                V.Count = 0;
                for (int32 J = 0; J < 4; ++J)
                {
                    const float W = R.F32();
                    if (W < 0 || W > 1.001f) return false;
                    if (W == 0) continue;
                    if (V.Bone[J] >= 1024) return false;
                    PaletteSize = FMath::Max(PaletteSize, V.Bone[J] + 1);
                    V.Bone[V.Count] = V.Bone[J];
                    V.Weight[V.Count++] = W;
                    Total += W;
                }
                for (int32 J = 0; J < V.Count; ++J) V.Weight[J] /= Total;
            }
        }

        // X=-Z, Y=X, Z=Y changes handedness. Reverse the winding once here.
        Indices.Reserve(Corners);
        for (uint32 I = 0; I < Corners; I += 3)
        {
            const uint32 A = IndicesSent ? R.U32() : I;
            const uint32 B = IndicesSent ? R.U32() : I+1;
            const uint32 C = IndicesSent ? R.U32() : I+2;
            if (A >= Vertices || B >= Vertices || C >= Vertices) return false;
            if (A == B || A == C || B == C) continue;
            Indices.Add(A);
            Indices.Add(C);
            Indices.Add(B);
        }
        if (!R.Good() || Indices.IsEmpty()) return false;
        MakeBasis((Attr & Normal) != 0);
        return true;
    }

    // Work on the indexed mesh in O(vertices + triangles). Never weld
    // coincident vertices across clothing, fracture or UV seams.
    void FSurface::MakeBasis(bool bHasNormals)
    {
        TArray<FVector> Bitangents;
        Bitangents.SetNumZeroed(Positions.Num());
        Tangents.SetNum(Positions.Num());
        for (FProcMeshTangent& T : Tangents) T.TangentX = FVector::ZeroVector;

        for (int32 I = 0; I < Indices.Num(); I += 3)
        {
            const int32 A = Indices[I], B = Indices[I+1], C = Indices[I+2];
            const FVector E1 = Positions[B] - Positions[A];
            const FVector E2 = Positions[C] - Positions[A];
            if (!bHasNormals)
            {
                const FVector Face = E2 ^ E1;
                Normals[A] += Face;
                Normals[B] += Face;
                Normals[C] += Face;
            }
            const FVector2D D1 = TexCoords[B] - TexCoords[A];
            const FVector2D D2 = TexCoords[C] - TexCoords[A];
            const double Det = D1.X * D2.Y - D1.Y * D2.X;
            if (FMath::Abs(Det) < 1.e-12) continue;
            const FVector T = (E1 * D2.Y - E2 * D1.Y) / Det;
            const FVector V = (E2 * D1.X - E1 * D2.X) / Det;
            for (int32 Index : {A, B, C})
            {
                Tangents[Index].TangentX += T;
                Bitangents[Index] += V;
            }
        }
        for (int32 I = 0; I < Positions.Num(); ++I)
        {
            FVector& N = Normals[I];
            N = N.GetSafeNormal(UE_SMALL_NUMBER, FVector::UpVector);
            FVector& T = Tangents[I].TangentX;
            T -= N * (T | N);
            if (!T.Normalize())
            {
                FVector Other;
                N.FindBestAxisVectors(T, Other);
            }
            Tangents[I].bFlipTangentY = ((N ^ T) | Bitangents[I]) < 0;
        }
    }

    // One static render resource per prototype, shared by every sector.
    // The simulation owns contacts, including the holes between fragments.
    UStaticMesh* FSurface::GetStaticMesh()
    {
        if (StaticMesh.IsValid()) return StaticMesh.Get();
        FMeshDescription Description;
        FStaticMeshAttributes Attributes(Description);
        Attributes.Register();
        Description.ReserveNewVertices(Positions.Num());
        Description.ReserveNewVertexInstances(Positions.Num());
        Description.ReserveNewTriangles(Indices.Num() / 3);
        Description.ReserveNewEdges(Indices.Num());
        const FName Slot(TEXT("Surface"));
        const FPolygonGroupID Group = Description.CreatePolygonGroup();
        Attributes.GetPolygonGroupMaterialSlotNames()[Group] = Slot;
        auto P = Attributes.GetVertexPositions();
        auto N = Attributes.GetVertexInstanceNormals();
        auto T = Attributes.GetVertexInstanceTangents();
        auto Sign = Attributes.GetVertexInstanceBinormalSigns();
        auto ST = Attributes.GetVertexInstanceUVs();
        auto C = Attributes.GetVertexInstanceColors();
        ST.SetNumChannels(DetailCoords.IsEmpty() ? 1 : 2);
        TArray<FVertexInstanceID> IDs;
        IDs.Reserve(Positions.Num());
        for (int32 I = 0; I < Positions.Num(); ++I)
        {
            const FVertexID Vertex = Description.CreateVertex();
            const FVertexInstanceID Corner = Description.CreateVertexInstance(Vertex);
            IDs.Add(Corner);
            P[Vertex] = FVector3f(Positions[I]);
            N[Corner] = FVector3f(Normals[I]);
            T[Corner] = FVector3f(Tangents[I].TangentX);
            Sign[Corner] = Tangents[I].bFlipTangentY ? -1.f : 1.f;
            ST.Set(Corner, 0, FVector2f(TexCoords[I]));
            if (!DetailCoords.IsEmpty()) ST.Set(Corner, 1, FVector2f(DetailCoords[I]));
            // The fast build converts these back to sRGB bytes. Preserve
            // the same packed shader masks as on the procedural draw path.
            const FLinearColor Value = Colors.IsEmpty() ? FLinearColor::White : FLinearColor::FromSRGBColor(Colors[I]);
            C[Corner] = FVector4f(Value.R, Value.G, Value.B, Value.A);
        }
        for (int32 I = 0; I < Indices.Num(); I += 3)
        {
            const FVertexInstanceID Corners[3] = {IDs[Indices[I]], IDs[Indices[I+1]], IDs[Indices[I+2]]};
            Description.CreateTriangle(Group, Corners);
        }

        UStaticMesh* Mesh = NewObject<UStaticMesh>(GetTransientPackage(), NAME_None, RF_Transient);
        Mesh->GetStaticMaterials().Emplace(UMaterial::GetDefaultMaterial(MD_Surface), Slot);
        UStaticMesh::FBuildMeshDescriptionsParams Options;
        Options.bFastBuild = true;
        Options.bCommitMeshDescription = false;
        Options.bMarkPackageDirty = false;
        auto& Precision = Options.PerLODOverrides.AddDefaulted_GetRef();
        Precision.bUseFullPrecisionUVs = true;
        Precision.bUseHighPrecisionTangentBasis = true;
        if (!Mesh->BuildFromMeshDescriptions({&Description}, Options)) return nullptr;
        StaticMesh.Reset(Mesh);
        return Mesh;
    }

    struct FInstance
    {
        TWeakObjectPtr<UMeshComponent> Component;
        TSharedPtr<FSurface> Surface;
        uint32 Flags = 0;

        void Release()
        {
            if (UMeshComponent* Mesh = Component.Get()) Mesh->DestroyComponent();
        }
    };
}

struct FSceneGeometry::FImpl
{
    using FSurface = UninsurableGeometry::FSurface;
    using FInstance = UninsurableGeometry::FInstance;
    FImpl(AActor* InOwner, USceneComponent* InViewRoot) : Owner(InOwner), ViewRoot(InViewRoot) {}

    ~FImpl()
    {
        for (auto& Pair : Instances) Pair.Value.Release();
        for (auto& Pair : Prints) if (Pair.Value.IsValid()) Pair.Value->DestroyComponent();
    }

    TMap<uint32,TWeakObjectPtr<UDecalComponent>> Prints;
    TStrongObjectPtr<UMaterial> Spatter;
    TStrongObjectPtr<UMaterial> Pool;

    bool Project(uint32 ID, FSceneReader& R)
    {
        const bool bPool = R.U8() != 0;
        const FTransform Pose = R.Transform();
        if (!R.Good() || !Owner.IsValid()) return false;
        UDecalComponent* Decal = Prints.FindRef(ID).Get();
        if (!Decal)
        {
            auto& Parent = bPool ? Pool : Spatter;
            if (!Parent.IsValid())
                Parent.Reset(LoadObject<UMaterial>(nullptr, bPool ? TEXT("/Game/Surfaces/M_Pool.M_Pool") :
                                                                    TEXT("/Game/Surfaces/M_Spatter.M_Spatter")));
            if (!Parent.IsValid()) return false;
            Decal = NewObject<UDecalComponent>(Owner.Get());
            Decal->SetupAttachment(Owner->GetRootComponent());
            Decal->DecalSize = FVector(50.);
            Decal->SetFadeScreenSize(.0015f);
            Decal->SetDecalMaterial(Parent.Get());
            Decal->SetRelativeTransform(Pose);
            Decal->RegisterComponent();
            Prints.Add(ID, Decal);
        }
        else Decal->SetRelativeTransform(Pose);
        return true;
    }

    TWeakObjectPtr<AActor> Owner;
    USceneComponent* ViewRoot;
    FSurfaceLibrary Materials;
    FLinearColor Flows = FLinearColor::Transparent;
    TArray<FLinearColor, TInlineAllocator<16>> Waves;
    TMap<uint32, TSharedPtr<FSurface>> Definitions;
    TMap<uint32, FInstance> Instances;
    TArray<FInstancedStaticMeshInstanceData> Changes;
    TArray<FInstancedStaticMeshInstanceData> DarkSlots;
    TArray<int32> RemovedSlots;
    FSceneSlivers Sprays;
    TArray<FTransform> NewSlots;

    // Reuse pose scratch buffers. The procedural draw copies them before
    // the next call, so there is no per-character scratch allocation.
    TArray<FMatrix> Bones;
    TArray<FVector> Deformed;
    TArray<FVector> NormalBuffer;
    TArray<FProcMeshTangent> TangentBuffer;

    bool Define(uint32 ID, FSceneReader& R)
    {
        TSharedPtr<FSurface> Surface = MakeShared<FSurface>();
        if (!Surface->Decode(R)) return false;
        Definitions.Add(ID, MoveTemp(Surface));
        return true;
    }

    bool FillBatch(UInstancedStaticMeshComponent* ISM, int32 First = 0);
    bool ResizeBatch(uint32 ID, FSceneReader& R);
    bool Spawn(uint32 ID, FSceneReader& R);
    bool Batch(uint32 ID, FSceneReader& R);
    bool Pose(uint32 ID, FSceneReader& R);
};


// A particle burst or a fractured sector often changes just the live count.
// Keep the component, render buffers and persistent slot indices intact.
bool FSceneGeometry::FImpl::FillBatch(UInstancedStaticMeshComponent* ISM, int32 First)
{
    const int32 Count = First + Changes.Num();
    const int32 Old = ISM->GetInstanceCount();
    if (Old < Count)
    {
        NewSlots.Init(FTransform::Identity, Count - Old);
        ISM->AddInstances(NewSlots, false, false, false);
    }
    if (Old > Count)
    {
        RemovedSlots.Reset(Old-Count);
        for (int32 I = Old-1; I >= Count; --I) RemovedSlots.Add(I);
        if (!ISM->RemoveInstances(RemovedSlots, true)) return false;
    }
    if (!Changes.IsEmpty() && !ISM->BatchUpdateInstancesData(First, Changes.Num(), Changes.GetData(), false, true)) return false;
    if (ISM->IsRegistered()) ISM->MarkRenderInstancesDirty();
    return true;
}

// Keep the common prefix in Unreal. The packet supplies all newly visible
// slots, even ones that were written while hidden. Op 4 patches the prefix.
bool FSceneGeometry::FImpl::ResizeBatch(uint32 ID, FSceneReader& R)
{
    const uint32 Old = R.U32(), Count = R.U32();
    const FInstance* Instance = Instances.Find(ID);
    auto* ISM = Instance ? Cast<UInstancedStaticMeshComponent>(Instance->Component.Get()) : nullptr;
    if (!R.Good() || !ISM || Old != uint32(ISM->GetInstanceCount()) || !Count || Count > 1000000) return false;
    const uint32 First = FMath::Min(Old, Count);
    if (R.Remaining() < int32((Count - First) * 48)) return false;
    Changes.Reset(Count - First);
    for (uint32 I = First; I < Count; ++I) Changes.Emplace(UninsurableGeometry::ReadAffine(R));
    return R.Good() && FillBatch(ISM, First);
}

bool FSceneGeometry::FImpl::Spawn(uint32 ID, FSceneReader& R)
{
    const uint32 MeshID = R.U32();
    const FString Key = R.Str();
    const FLinearColor Tint{R.F32(), R.F32(), R.F32(), R.F32()};
    const FLinearColor Base = FLinearColor::FromSRGBColor(Tint.ToFColor(false));
    const float Roughness = R.F32(), Metallic = R.F32(), Emission = R.F32();
    const uint32 Flags = R.U32();
    // Keep material coordinates in metres, independent of world movement.
    const FVector Origin = (Flags & UninsurableGeometry::StoneOrigin)
        ? FSceneReader::Direction(R.Vec()) : FVector::ZeroVector;
    const FTransform World = R.Transform();
    const uint32 Count = R.U32();
    if (!R.Good() || Count > 1000000 || R.Remaining() < int32(Count * 48) || !Owner.IsValid()) return false;
    const TSharedPtr<FSurface> Def = Definitions.FindRef(MeshID);
    if (!Def) return false;

    UMeshComponent* Draw;
    if (Count)
    {
        Changes.Reset(Count);
        for (uint32 I = 0; I < Count; ++I) Changes.Emplace(UninsurableGeometry::ReadAffine(R));
        if (!R.Good()) return false;
        const FInstance* Existing = Instances.Find(ID);
        if (Existing && Existing->Surface == Def && Existing->Flags == Flags)
        {
            if (auto* Active = Cast<UInstancedStaticMeshComponent>(Existing->Component.Get()))
            {
                Active->SetRelativeTransform(World);
                if (!(Flags & UninsurableGeometry::ShadowOnly))
                    Active->SetMaterial(0, Materials.Resolve(Key, Base, Roughness, Metallic, Emission, Flags));
                return FillBatch(Active);
            }
        }
        UStaticMesh* Static = Def->GetStaticMesh();
        if (!Static) return false;
        auto* ISM = NewObject<UInstancedStaticMeshComponent>(Owner.Get(), NAME_None, RF_Transient);
        ISM->SetCanEverAffectNavigation(false);
        ISM->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        ISM->SetStaticMesh(Static);
        if (!FillBatch(ISM))
        {
            ISM->DestroyComponent();
            return false;
        }
        Draw = ISM;
    }
    else if (Def->StaticMesh.IsValid() && Def->Influences.IsEmpty())
    {
        // A piece detaching from a batch can keep the same GPU geometry.
        auto* Piece = NewObject<UStaticMeshComponent>(Owner.Get(), NAME_None, RF_Transient);
        Piece->SetCanEverAffectNavigation(false);
        Piece->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Piece->SetStaticMesh(Def->StaticMesh.Get());
        Draw = Piece;
    }
    else
    {
        auto* Proc = NewObject<UProceduralMeshComponent>(Owner.Get(), NAME_None, RF_Transient);
        Proc->SetCanEverAffectNavigation(false);
        Proc->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Proc->CreateMeshSection(0, Def->Positions, Def->Indices, Def->Normals, Def->TexCoords,
            Def->DetailCoords, {}, {}, Def->Colors, Def->Tangents, false);
        Draw = Proc;
    }

    const bool bFirstPerson = (Flags & UninsurableGeometry::FirstPerson) != 0;
    const bool bOpaqueWorld = !bFirstPerson && !(Flags & UninsurableGeometry::Transparent);
    Draw->SetMobility(EComponentMobility::Movable);
    Draw->SetGenerateOverlapEvents(false);
    Draw->SetCastShadow(bOpaqueWorld && !(Flags & UninsurableGeometry::NoShadow));
    Draw->SetReceivesDecals(bOpaqueWorld);
    if (bFirstPerson)
    {
        Draw->SetFirstPersonPrimitiveType(EFirstPersonPrimitiveType::FirstPerson);
        // Keep the room lights and also receive the camera's private fill.
        Draw->SetLightingChannels(true, true, false);
        Draw->SetVisibleInRayTracing(false);
    }
    if (Flags & UninsurableGeometry::ShadowOnly)
    {
        // Box and reinforcement proxies follow the source slots and holes.
        // Keep them out of the color pass, reflections and photo camera.
        Draw->SetCastHiddenShadow(true);
        Draw->SetHiddenInGame(true);
    }
    else
    {
        Draw->SetMaterial(0, Materials.Resolve(Key, Base, Roughness, Metallic, Emission, Flags));
    }
    // Streamed poses are in simulation world space. Only first-person
    // primitives inherit the pending camera correction around the eye.
    Draw->SetupAttachment(bFirstPerson ? ViewRoot : Owner->GetRootComponent());
    Draw->SetAbsolute(!bFirstPerson, !bFirstPerson, true);
    Draw->SetRelativeTransform(World);
    if (Flags & UninsurableGeometry::StoneOrigin)
        Draw->SetCustomPrimitiveDataVector4(0, FVector4(Origin, 1.));
    FInstance& Instance = Instances.FindOrAdd(ID);
    Instance.Release();
    Instance.Component = Draw;
    Instance.Surface = Def;
    Instance.Flags = Flags;
    Draw->RegisterComponent();
    return true;
}

bool FSceneGeometry::FImpl::Batch(uint32 ID, FSceneReader& R)
{
    const uint32 Count = R.U32();
    if (!R.Good() || Count > 1000000 || R.Remaining() < int32(Count * 52)) return false;
    const FInstance* Instance = Instances.Find(ID);
    auto* ISM = Instance ? Cast<UInstancedStaticMeshComponent>(Instance->Component.Get()) : nullptr;
    if (!ISM) return false;
    const uint32 Capacity = uint32(ISM->GetInstanceCount());
    // Most dirty slots are contiguous. Upload runs instead of issuing a
    // full transform update and rebuilding the scene proxy for each piece.
    Changes.Reset(Count);
    uint32 Start = 0;
    for (uint32 I = 0; I < Count; ++I)
    {
        const uint32 Index = R.U32();
        const FMatrix Local = UninsurableGeometry::ReadAffine(R);
        if (!R.Good() || Index >= Capacity) return false;
        if (!Changes.IsEmpty() && Index != Start + uint32(Changes.Num()))
        {
            if (!ISM->BatchUpdateInstancesData(Start, Changes.Num(), Changes.GetData(), false, true)) return false;
            Changes.Reset();
        }
        if (Changes.IsEmpty()) Start = Index;
        Changes.Emplace(Local);
    }
    if (Changes.IsEmpty()) return true;
    if (!ISM->BatchUpdateInstancesData(Start, Changes.Num(), Changes.GetData(), false, true)) return false;
    ISM->MarkRenderInstancesDirty();
    return true;
}

bool FSceneGeometry::FImpl::Pose(uint32 ID, FSceneReader& R)
{
    const uint32 Count = R.U32();
    const FInstance* Instance = Instances.Find(ID);
    auto* Proc = Instance ? Cast<UProceduralMeshComponent>(Instance->Component.Get()) : nullptr;
    if (!Proc || !R.Good() || Count > 1024 || R.Remaining() < int32(Count * 48)) return false;
    const FSurface& Def = *Instance->Surface;
    if (Def.Influences.IsEmpty() || Count < Def.PaletteSize) return false;

    Bones.Reset(Count);
    for (uint32 I = 0; I < Count; ++I) Bones.Add(UninsurableGeometry::ReadAffine(R));
    if (!R.Good()) return false;

    const int32 Size = Def.Positions.Num();
    Deformed.SetNumUninitialized(Size, EAllowShrinking::No);
    NormalBuffer.SetNumUninitialized(Size, EAllowShrinking::No);
    TangentBuffer.SetNum(Size, EAllowShrinking::No);
    // Each matrix already includes the inverse bind. Always deform the bind
    // positions, never the previous frame, even during ragdoll transitions.
    ParallelFor(TEXT("UninsurableSkin"), Size, 4096, [&](int32 I)
    {
        const auto& V = Def.Influences[I];
        if (V.Count == 0)
        {
            Deformed[I] = Def.Positions[I];
            NormalBuffer[I] = Def.Normals[I];
            TangentBuffer[I] = Def.Tangents[I];
            return;
        }

        // Most vertices follow one joint. For blended seams compute one
        // weighted matrix before moving position and tangent frame.
        FMatrix M = Bones[V.Bone[0]];
        if (V.Count > 1)
        {
            M *= V.Weight[0];
            for (int32 J = 1; J < V.Count; ++J) M += Bones[V.Bone[J]] * V.Weight[J];
        }
        Deformed[I] = FVector(M.TransformPosition(Def.Positions[I]));
        FVector N(M.TransformVector(Def.Normals[I]));
        FVector T(M.TransformVector(Def.Tangents[I].TangentX));
        N = N.GetSafeNormal(UE_SMALL_NUMBER, Def.Normals[I]);
        NormalBuffer[I] = N;
        T -= N * (T | N);
        T = T.GetSafeNormal(UE_SMALL_NUMBER, Def.Tangents[I].TangentX);
        TangentBuffer[I] = FProcMeshTangent(T, Def.Tangents[I].bFlipTangentY);
    });
    Proc->UpdateMeshSection(0, Deformed, NormalBuffer, {}, {}, TangentBuffer);
    return true;
}

FSceneGeometry::FSceneGeometry(AActor* InOwner, USceneComponent* ViewRoot)
    : Implementation(MakeUnique<FImpl>(InOwner, ViewRoot))
{
}

FSceneGeometry::~FSceneGeometry() = default;

bool FSceneGeometry::Motion(FSceneReader& R, float& SimulationTime)
{
    const float Clock = R.F32();
    const uint8 Count = R.U8();
    if (Count > 16) return false;
    auto ReadVector = [&R]()
    {
        FLinearColor Value;
        Value.R = R.F32();
        Value.G = R.F32();
        Value.B = R.F32();
        Value.A = R.F32();
        return Value;
    };
    const FLinearColor Flow = ReadVector();
    auto& Waves = Implementation->Waves;
    Waves.SetNumUninitialized(Count);
    for (int32 i=0; i<Count; ++i) Waves[i] = ReadVector();
    if (!R.Good()) return false;
    SimulationTime = Clock;
    Implementation->Flows = Flow;
    return true;
}

void FSceneGeometry::Animate(float Clock)
{
    Implementation->Materials.UpdateMotion(Clock, Implementation->Flows, Implementation->Waves);
}

bool FSceneGeometry::UpdateSprays(float Seconds, bool Received, FSceneReader* Reference)
{
    FImpl& Scene = *Implementation;
    auto& Spray = Scene.Sprays;
    // Every snapshot replaces the complete list. A missing command retires it.
    if (Received && !Reference) Spray.Sources.Reset();
    if (Spray.Sources.IsEmpty()) return true;
    if (!Received)
    {
        // Never advance indefinitely during a stall. A snapshot resynchronizes
        // every age, including pauses, slow motion and recycled emitters.
        if (Seconds <= 0.f || Spray.Elapsed >= .05) return true;
        Spray.Elapsed = FMath::Min(.05, Spray.Elapsed + Seconds);
    }

    Scene.Changes.Reset();
    Scene.DarkSlots.Reset();
    Spray.Evaluate([&](bool Dark, const FMatrix& Pose) {
        (Dark ? Scene.DarkSlots : Scene.Changes).Emplace(Pose);
    });

    const bool Compare = Reference && Spray.Verify;
    const int32 Count = Scene.Changes.Num() + Scene.DarkSlots.Num();
    double MaxDistance = 0.;
    const auto Submit = [&](uint32 ID) {
        const auto* Instance = Scene.Instances.Find(ID);
        auto* ISM = Instance ? Cast<UInstancedStaticMeshComponent>(Instance->Component.Get()) : nullptr;
        if (!ISM) return false;
        if (Compare)
        {
            const uint32 ExpectedCount = Reference->U32();
            if (ExpectedCount != uint32(Scene.Changes.Num()))
            {
                UE_LOG(LogTemp, Error, TEXT("Spray %u reference %u instances, received %d"), ID, ExpectedCount, Scene.Changes.Num());
                return false;
            }
            for (const auto& Slot : Scene.Changes)
            {
                const FMatrix Expected = UninsurableGeometry::ReadAffine(*Reference);
                MaxDistance = FMath::Max(MaxDistance, FVector::Dist(Expected.GetOrigin(), Slot.Transform.GetOrigin()));
                // Godot sends float metres. Compare translation in centimetres
                // separately from the three dimensionless basis vectors.
                if (!Reference->Good() || MaxDistance > .001 ||
                    !Expected.GetScaledAxis(EAxis::X).Equals(Slot.Transform.GetScaledAxis(EAxis::X), .00001) ||
                    !Expected.GetScaledAxis(EAxis::Y).Equals(Slot.Transform.GetScaledAxis(EAxis::Y), .00001) ||
                    !Expected.GetScaledAxis(EAxis::Z).Equals(Slot.Transform.GetScaledAxis(EAxis::Z), .00001))
                {
                    UE_LOG(LogTemp, Error, TEXT("Spray %u mismatched pose, maximum distance %.8f cm"), ID, MaxDistance);
                    return false;
                }
            }
        }
        return Scene.FillBatch(ISM);
    };
    if (!Submit(Spray.Bright)) return false;
    Swap(Scene.Changes, Scene.DarkSlots);
    if (!Submit(Spray.Dark)) return false;
    if (Compare) UE_LOG(LogTemp, Display, TEXT("Uninsurable spray parity %d max %.8f cm"), Count, MaxDistance);
    return true;
}

bool FSceneGeometry::Read(uint8 Op, FSceneReader& R)
{
    if (Op == 24) return Implementation->Sprays.Read(R) && UpdateSprays(0.f, true, &R);
    const uint32 ID = R.U32();
    if (!R.Good()) return false;
    FImpl& Scene = *Implementation;
    switch (Op)
    {
        case 1: return Scene.Define(ID, R);
        case 2: return Scene.Spawn(ID, R);
        case 3:
        {
            const FTransform World = R.Transform();
            const auto* Instance = Scene.Instances.Find(ID);
            if (!R.Good() || !Instance || !Instance->Component.IsValid()) return false;
            Instance->Component->SetRelativeTransform(World, false, nullptr, ETeleportType::TeleportPhysics);
            return true;
        }
        case 4: return Scene.Batch(ID, R);
        case 5: return Scene.Pose(ID, R);
        case 6:
            if (auto* Instance = Scene.Instances.Find(ID)) Instance->Release();
            Scene.Instances.Remove(ID);
            return true;
        case 7:
            Scene.Definitions.Remove(ID);
            return true;
        case 8: return Scene.ResizeBatch(ID, R);
        case 25: return Scene.Project(ID, R);
        case 26:
            if (auto* Decal = Scene.Prints.FindRef(ID).Get()) Decal->DestroyComponent();
            Scene.Prints.Remove(ID);
            return true;
        default: return false;
    }
}
