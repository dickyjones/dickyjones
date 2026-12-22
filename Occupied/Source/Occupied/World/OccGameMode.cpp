#include "World/OccGameMode.h"

#include "Engine/World.h"
#include "GameFramework/Controller.h"
#include "Player/OccPlayerCharacter.h"
#include "Player/OccPlayerController.h"
#include "Rules/OccBody.h"
#include "World/OccGreyboxRoom.h"

AOccGameMode::AOccGameMode()
{
	DefaultPawnClass = AOccPlayerCharacter::StaticClass();
	PlayerControllerClass = AOccPlayerController::StaticClass();
}

void AOccGameMode::RestartPlayer(AController* NewPlayer)
{
	if (!NewPlayer || NewPlayer->IsPendingKillPending())
	{
		return;
	}
	// The player is placed before play begins, so this is the first moment the room is needed.
	if (!Room)
	{
		Room = GetWorld()->SpawnActor<AOccGreyboxRoom>();
		Room->Build(TEXT("grey_room"));
	}
	FTransform Start = Room->GetSpawnFeet();
	// Characters are placed by their middle. The extra 2 cm lets her settle onto the floor.
	Start.AddToTranslation(FVector(0.0, 0.0, OccRules::Body::Height * 0.5 + 2.0));
	RestartPlayerAtTransform(NewPlayer, Start);
}
