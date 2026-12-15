#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "GameFramework/PlayerController.h"
#include "InsuranceGameMode.generated.h"

struct FInsuranceSession;

UCLASS()
class AInsuranceGameMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    AInsuranceGameMode();
};

UCLASS()
class AInsuranceController : public APlayerController
{
    GENERATED_BODY()
public:
    AInsuranceController();
    virtual void BeginPlay() override;
    virtual void EndPlay(const EEndPlayReason::Type Reason) override;
    virtual void Tick(float DeltaSeconds) override;
    virtual bool InputKey(const FInputKeyEventArgs& Params) override;
    FInsuranceSession* Session = nullptr;
};

UCLASS()
class AInsuranceHUD : public AHUD
{
    GENERATED_BODY()
public:
    virtual void DrawHUD() override;
};
