#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "OccGreyboxRoom.generated.h"

class UMaterialInterface;
class UStaticMesh;

/** Builds a room out of plain blocks from a JSON file in Content/Data/rooms. */
UCLASS()
class OCCUPIED_API AOccGreyboxRoom : public AActor
{
	GENERATED_BODY()

public:
	AOccGreyboxRoom();

	/** RoomId is the file name without .json. Returns false, and says why on screen, if the file is unusable. */
	bool Build(const FString& RoomId);

	/** Where the player's feet go, and which way they face. */
	const FTransform& GetSpawnFeet() const { return SpawnFeet; }

private:
	void AddBox(const FString& Name, const FVector& Min, const FVector& Max, float Shade);
	void AddLight(const FVector& Location, float Lumens, float Kelvin);

	UPROPERTY()
	TObjectPtr<UStaticMesh> BlockMesh;

	UPROPERTY()
	TObjectPtr<UMaterialInterface> BlockMaterial;

	FTransform SpawnFeet = FTransform::Identity;
};
