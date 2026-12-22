#pragma once

#include "CoreMinimal.h"
#include "GameFramework/PlayerController.h"
#include "OccPlayerController.generated.h"

class SWidget;
class UInputAction;
class UInputMappingContext;
struct FInputActionValue;

/** Turns keys, mouse and gamepad into walking and looking, and owns the menu. */
UCLASS(Config = Game)
class OCCUPIED_API AOccPlayerController : public APlayerController
{
	GENERATED_BODY()

public:
	void OpenMenu();
	void CloseMenu();

protected:
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type EndPlayReason) override;
	virtual void SetupInputComponent() override;

private:
	void OnMove(const FInputActionValue& Value);
	void OnLookMouse(const FInputActionValue& Value);
	void OnLookStick(const FInputActionValue& Value);
	void OnMenu(const FInputActionValue& Value);

	/** Degrees.X turns right, Degrees.Y looks up. */
	void Turn(const FVector2D& Degrees);
	void Quit();
	void RemoveMenuWidget();

	/** Builds one action per entry in Content/Data/input_bindings.json. */
	void LoadBindings();

	UPROPERTY(Config)
	float MouseDegreesPerCount = 0.07f;

	UPROPERTY(Config)
	float StickDegreesPerSecond = 140.0f;

	UPROPERTY(Config)
	bool bInvertLook = false;

	UPROPERTY()
	TObjectPtr<UInputMappingContext> Bindings;

	UPROPERTY()
	TMap<FName, TObjectPtr<UInputAction>> Actions;

	TSharedPtr<SWidget> MenuWidget;
};
