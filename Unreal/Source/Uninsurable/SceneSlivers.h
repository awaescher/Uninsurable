#pragma once

#include "CoreMinimal.h"
#include "SceneReader.h"

// Analytic, non-colliding stone spray. Keep the simulation's metres and
// basis until writing the instance buffer. The parity fixture also runs
// src/ue_particles.gd on the exact same sources and compares every pose.
struct FSceneSlivers
{
    struct FSource
    {
        uint32 Start, Count;
        double Age, Power, Shutter;
        FVector Origin, Normal, Incoming, Rebound;
    };

    TArray<FVector> Scales, Spokes;
    TArray<FSource> Sources;
    uint32 Bright = 0, Dark = 0;
    double Elapsed = 0.;
    bool Verify = false;

    bool Read(FSceneReader& R)
    {
        Bright = R.U32();
        Dark = R.U32();
        if (Bright == Dark) return false;
        if (R.U8())
        {
            Scales.SetNumUninitialized(1024);
            Spokes.SetNumUninitialized(1024);
            for (FVector& V : Scales) V = R.Vec();
            for (FVector& V : Spokes) V = R.Vec();
        }
        const uint32 N = R.U32();
        if (!R.Good() || Scales.IsEmpty() || N == 0 || N > 64 || R.Remaining() < int32(N*68+1)) return false;
        Sources.Reset(N);
        for (uint32 I=0; I<N; ++I)
        {
            FSource& S = Sources.AddDefaulted_GetRef();
            S.Start = R.U32();
            S.Count = R.U32();
            S.Age = R.F32();
            S.Power = R.F32();
            S.Shutter = R.F32();
            S.Origin = R.Vec();
            S.Normal = R.Vec();
            S.Incoming = R.Vec();
            S.Rebound = R.Vec();
            if (S.Start >= 1024 || S.Count > 360 || S.Age < 0. || S.Age > 2. ||
                S.Power < 0. || S.Power > 2. || S.Shutter < 0. || S.Shutter > 1.) return false;
        }
        Elapsed = 0.;
        Verify = R.U8() != 0;
        return R.Good();
    }

    template<class Emit>
    void Evaluate(Emit&& Place) const
    {
        for (const FSource& S : Sources)
        {
            const FVector Side = (S.Normal ^ (FMath::Abs(S.Normal.Y) > .95 ?
                FVector(1.,0.,0.) : FVector(0.,1.,0.))).GetSafeNormal();
            const FVector Along = S.Normal ^ Side;
            for (uint32 I=0; I<S.Count; ++I)
            {
                const uint32 J = (S.Start+I)&1023;
                const FVector& H = Scales[J];
                const FVector& B = Scales[(J+193)&1023];
                const FVector& C = Scales[(J+509)&1023];
                const double T = S.Age + Elapsed - .018*B.Y - (C.X > .77 ? .133*B.Y*B.Y : 0.);
                const double Life = .36 + .61*C.Y;
                if (T <= 0. || T >= Life) continue;
                const FVector Radial = Side*Spokes[J].X + Along*Spokes[J].Y;
                const FVector Fan = C.X > .64 ? S.Normal*(.09+.59*B.X)+Radial :
                    (C.X < .34 ? S.Incoming : S.Rebound)+Radial*(.1+1.28*B.X);
                const FVector Dir = (Fan+S.Normal*FMath::Max(0.,.06-(S.Normal|Fan))).GetSafeNormal();
                const double Flake = FMath::Square(H.Y*H.Y*H.Y);
                const double Drag = 3.18-1.99*Flake;
                FVector Velocity = Dir*((4.1+12.7*H.Z)*(1.-.39*Flake)*(.66+.39*S.Power));
                Velocity.Y += .36+1.62*B.Z;
                const double Ease = FMath::Exp(-T*Drag), Gravity = 5.1+5.*Flake;
                FVector P = S.Origin + Velocity*((1.-Ease)/Drag);
                P.Y -= .5*Gravity*T*T;
                if (P.Y < -.025) continue;
                const double Fade = FMath::SmoothStep(0.,.009,T)*(1.-FMath::SmoothStep(Life*.66,Life,T))
                    * FMath::SmoothStep(-.025,.046,P.Y);
                const double Width = (.005+.012*B.Z+.065*Flake*Flake)*(.5+.47*S.Power)*Fade;
                if (Width < .001) continue;

                double SX,CX,SZ,CZ;
                FMath::SinCos(&SX,&CX,B.X*UE_DOUBLE_TWO_PI-T*(5.+13.*B.Y));
                FMath::SinCos(&SZ,&CZ,C.Z*UE_DOUBLE_TWO_PI+T*(8.+23.*C.Y));
                FVector Motion = Velocity * Ease;
                Motion.Y -= Gravity*T;
                const FVector Axis = Motion.GetSafeNormal();
                const FVector Stretch = Axis*(FMath::Min(1.26,.105*Motion.Length())*(1.-Flake)*S.Shutter);
                const auto Column = [&](FVector V, double Scale) {
                    return FSceneReader::Direction((V+Stretch*(Axis|V))*(Width*Scale));
                };
                const FVector X = Column({CZ,CX*SZ,SX*SZ},.84+.71*B.X);
                const FVector Y = Column({-SZ,CX*CZ,SX*CZ},.72+.33*B.X);
                const FVector Z = Column({0.,-SX,CX},.93+.35*B.X);
                Place(C.Z < .34, FMatrix(-Z,X,Y,FSceneReader::Point(P)));
            }
        }
    }
};
