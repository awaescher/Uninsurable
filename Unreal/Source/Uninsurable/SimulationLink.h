#pragma once
#include "CoreMinimal.h"
#include "HAL/PlatformProcess.h"

class FSocket;
class FSceneReader;

// Single producer and at most one outstanding scene snapshot. A slow render
// frame cannot queue up seconds of stale transforms or consume unbounded RAM.
class FSimulationLink
{
public:
    bool Launch();
    ~FSimulationLink();
    void Send(const FString& Row);
    bool Pump(TFunctionRef<bool(FSceneReader&)> ReadFrame);
    static FString DataDir();

private:
    FProcHandle Process;
    FSocket* Listener = nullptr;
    FSocket* Peer = nullptr;
    FString Session;
    TArray<uint8> Inbox;
    TArray<uint8> Outbox;
    int32 Expected = 32;
    double Started = 0;
    bool Connected = false;
    bool SendPending();
};
