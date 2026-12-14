#pragma once
#include "CoreMinimal.h"

// All fields are little endian. Do not retain views into the frame after Tick.
class FSceneReader
{
    const uint8* Data;
    int32 Size;
    int32 Offset = 0;
    bool Valid = true;

    template<typename T> T Next()
    {
        T Value{};
        if (!Valid || Remaining() < int32(sizeof(T))) { Fail(); return Value; }
        FMemory::Memcpy(&Value, Data + Offset, sizeof(T));
        Offset += sizeof(T);
        return Value;
    }
public:
    FSceneReader(const uint8* Bytes, int32 Length) : Data(Bytes), Size(Length) {}
    uint8 U8() { return Next<uint8>(); }
    uint32 U32() { return Next<uint32>(); }
    float F32()
    {
        float Value = Next<float>();
        if (!FMath::IsFinite(Value)) { Fail(); return 0.f; }
        return Value;
    }
    FString Str()
    {
        const uint32 Bytes = U32();
        if (Bytes > 1024*1024 || Bytes > uint32(Remaining())) { Fail(); return {}; }
        const FUTF8ToTCHAR Text(reinterpret_cast<const ANSICHAR*>(Data+Offset), int32(Bytes));
        Offset += Bytes;
        return FString(Text.Length(), Text.Get());
    }
    FVector Vec()
    {
        const float X = F32(), Y = F32(), Z = F32();
        return FVector(X, Y, Z);
    }
    int32 Remaining() const { return Size - Offset; }
    bool Good() const { return Valid; }
    void Fail() { Valid = false; }
    static FVector Direction(const FVector& V) { return {-V.Z, V.X, V.Y}; }
    static FVector Point(const FVector& V) { return Direction(V) * 100.; }
    FTransform Transform()
    {
        const FVector X = Direction(Vec()), Y = Direction(Vec()), Z = Direction(Vec());
        const FVector Location = Point(Vec());
        if (X.IsNearlyZero() && Y.IsNearlyZero() && Z.IsNearlyZero())
            return FTransform(FQuat::Identity, Location, FVector::ZeroVector);
        // Conjugate the Godot basis by the coordinate conversion. Flattened
        // scaling and additive shear are common on the procedural trim.
        const FMatrix M(-Z, X, Y, Location);
        FVector Forward = -Z, Right = X, Up = Y;
        FVector Scale(Forward.Length(), Right.Length(), Up.Length());
        if (M.Determinant() < 0) { Forward *= -1; Scale.X *= -1; }
        if (!Forward.Normalize()) Forward = FVector::CrossProduct(Right, Up).GetSafeNormal();
        Right -= Forward * FVector::DotProduct(Right, Forward);
        if (!Right.Normalize()) Right = FVector::CrossProduct(Up, Forward).GetSafeNormal();
        if (Forward.IsNearlyZero() || Right.IsNearlyZero())
            return FTransform(FQuat::Identity, Location, Scale);
        return FTransform(FRotationMatrix::MakeFromXY(Forward, Right).ToQuat(), Location, Scale);
    }
};
