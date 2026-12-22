#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "OccPlayerCharacter.generated.h"

class UCameraComponent;

/** The player's body. M0 only walks and looks. Lean, crouch, brisk walk and hands arrive with M1. */
UCLASS()
class OCCUPIED_API AOccPlayerCharacter : public ACharacter
{
	GENERATED_BODY()

public:
	AOccPlayerCharacter();

	/** Input.X is right, Input.Y is forward, relative to where she faces. */
	void Walk(const FVector2D& Input);

private:
	UPROPERTY(VisibleAnywhere, Category = "Occupied")
	TObjectPtr<UCameraComponent> Camera;
};
