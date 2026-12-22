#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "OccGameMode.generated.h"

class AOccGreyboxRoom;

/** Builds the test room and puts the player in it. */
UCLASS()
class OCCUPIED_API AOccGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AOccGameMode();

	virtual void RestartPlayer(AController* NewPlayer) override;

private:
	UPROPERTY()
	TObjectPtr<AOccGreyboxRoom> Room;
};
