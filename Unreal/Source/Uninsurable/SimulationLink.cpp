#include "SimulationLink.h"
#include "SceneReader.h"
#include "Common/TcpSocketBuilder.h"
#include "Interfaces/IPv4/IPv4Endpoint.h"
#include "Misc/Paths.h"
#include "SocketSubsystem.h"
#include "Sockets.h"

namespace
{
void CloseLocalSocket(FSocket*& Socket)
{
    if (!Socket) return;
    Socket->Close();
    ISocketSubsystem::Get(PLATFORM_SOCKETSUBSYSTEM)->DestroySocket(Socket);
    Socket = nullptr;
}
}

FString FSimulationLink::DataDir()
{
    return FPaths::ConvertRelativePathToFull(FPaths::ProjectContentDir() / TEXT("Simulation"));
}

bool FSimulationLink::Launch()
{
    FString Executable = DataDir() / TEXT("Simulation");
#if PLATFORM_WINDOWS
    Executable += TEXT(".exe");
#endif
    if (!IFileManager::Get().FileExists(*Executable) ||
        !IFileManager::Get().FileExists(*(DataDir() / TEXT("Simulation.pck"))))
    {
        UE_LOG(LogTemp, Error, TEXT("Missing simulation in %s. Run Unreal/Tools/stage.py."), *DataDir());
        return false;
    }
    Listener = FTcpSocketBuilder(TEXT("Local Simulation")).AsNonBlocking()
        .BoundToEndpoint(FIPv4Endpoint(FIPv4Address::InternalLoopback, 0)).Listening(1);
    if (!Listener) return false;
    Session = FGuid::NewGuid().ToString(EGuidFormats::Digits);
    const bool Silent = FParse::Param(FCommandLine::Get(), TEXT("NoSound"));
    FString Driver = Silent ? TEXT("--headless") : TEXT("--display-driver headless");
#if PLATFORM_MAC
    if (!Silent) Driver += TEXT(" --audio-driver CoreAudio");
#elif PLATFORM_WINDOWS
    if (!Silent) Driver += TEXT(" --audio-driver WASAPI");
#endif
    const bool Column = FParse::Param(FCommandLine::Get(), TEXT("UninsurableColumn"));
    const bool Lift = FParse::Param(FCommandLine::Get(), TEXT("UninsurableLift"));
    const bool Wardrobe = FParse::Param(FCommandLine::Get(), TEXT("UninsurableWardrobe")) ||
        FParse::Param(FCommandLine::Get(), TEXT("UninsurableFraming"));
    if (Column || Lift || Wardrobe) Driver += TEXT(" --fixed-fps 60");
    FString Args = FString::Printf(TEXT("%s --max-fps 120 -- --link=%d --session=%s"),
        *Driver, Listener->GetPortNo(), *Session);
    if (Column) Args += TEXT(" --ue-column");
    if (Lift) Args += TEXT(" --ue-lift");
    if (FParse::Param(FCommandLine::Get(), TEXT("UninsurableCpuSprays"))) Args += TEXT(" --ue-cpu-sprays");
    if (FParse::Param(FCommandLine::Get(), TEXT("UninsurableCheckSprays"))) Args += TEXT(" --ue-check-sprays");
    if (Wardrobe) Args += TEXT(" --ue-wardrobe");
    if (Column || Lift || Wardrobe || FParse::Param(FCommandLine::Get(), TEXT("UninsurablePointer")) ||
        FParse::Param(FCommandLine::Get(), TEXT("UninsurableTest")) ||
        FParse::Param(FCommandLine::Get(), TEXT("UninsurableTour"))) Args += TEXT(" --ue-review");
    Started = FPlatformTime::Seconds();
    Process = FPlatformProcess::CreateProc(*Executable, *Args, false, true, true, nullptr,
        0, *DataDir(), nullptr, nullptr);
    return Process.IsValid();
}

FSimulationLink::~FSimulationLink()
{
    if (Connected)
    {
        Send(TEXT("Q\n"));
        SendPending();
    }
    CloseLocalSocket(Peer);
    CloseLocalSocket(Listener);
    if (!Process.IsValid()) return;
    for (int32 I=0; I<100 && FPlatformProcess::IsProcRunning(Process); ++I)
        FPlatformProcess::Sleep(0.01f);
    if (FPlatformProcess::IsProcRunning(Process)) FPlatformProcess::TerminateProc(Process);
    FPlatformProcess::CloseProc(Process);
}

void FSimulationLink::Send(const FString& Row)
{
    if (!Connected) return;
    FTCHARToUTF8 Bytes(*Row);
    Outbox.Append(reinterpret_cast<const uint8*>(Bytes.Get()), Bytes.Length());
}

bool FSimulationLink::SendPending()
{
    if (Outbox.Num() > 1024*1024) return false;
    if (Outbox.Num())
    {
        int32 Sent = 0;
        if (!Peer->Send(Outbox.GetData(), Outbox.Num(), Sent))
            return ISocketSubsystem::Get(PLATFORM_SOCKETSUBSYSTEM)->GetLastErrorCode() == SE_EWOULDBLOCK;
        Outbox.RemoveAt(0, Sent, EAllowShrinking::No);
    }
    return true;
}

bool FSimulationLink::Pump(TFunctionRef<bool(FSceneReader&)> ReadFrame)
{
    if (!Process.IsValid() || !FPlatformProcess::IsProcRunning(Process)) return false;
    if (!Connected && FPlatformTime::Seconds()-Started > 60.) return false;
    if (!Peer)
    {
        bool Pending = false;
        if (!Listener->HasPendingConnection(Pending) || !Pending) return true;
        Peer = Listener->Accept(TEXT("Game View"));
        if (!Peer) return false;
        Peer->SetNonBlocking(true);
        Peer->SetNoDelay(true);
        int32 Actual;
        Peer->SetReceiveBufferSize(4*1024*1024, Actual);
        CloseLocalSocket(Listener);
    }
    uint32 Available = 0;
    while (Peer->HasPendingData(Available) && Available)
    {
        const int32 Count = FMath::Min(int32(Available), Expected-Inbox.Num());
        if (Count <= 0) return false;
        const int32 Offset = Inbox.AddUninitialized(Count);
        int32 Received = 0;
        if (!Peer->Recv(Inbox.GetData()+Offset, Count, Received) || Received <= 0) return false;
        Inbox.SetNum(Offset+Received, EAllowShrinking::No);
        if (Inbox.Num() != Expected) continue;
        if (!Connected)
        {
            FTCHARToUTF8 Nonce(*Session);
            if (FMemory::Memcmp(Inbox.GetData(), Nonce.Get(), 32) != 0) return false;
            Connected = true;
            Expected = 4;
        }
        else if (Expected == 4)
        {
            FMemory::Memcpy(&Expected, Inbox.GetData(), 4);
            // A movement packet is just a tag, camera, look feedback, FOV
            // and terminator before any optional pose commands.
            if (Expected < 66 || Expected > 256*1024*1024) return false;
            Inbox.Reserve(Expected);
        }
        else
        {
            FSceneReader Reader(Inbox.GetData(), Inbox.Num());
            if (!ReadFrame(Reader) || !Reader.Good() || Reader.Remaining()) return false;
            Inbox.Reset();
            Expected = 4;
            break;
        }
        Inbox.Reset();
    }
    return SendPending();
}
