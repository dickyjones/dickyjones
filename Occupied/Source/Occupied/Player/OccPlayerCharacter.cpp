#include "Player/OccPlayerCharacter.h"

#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Rules/OccBody.h"

AOccPlayerCharacter::AOccPlayerCharacter()
{
	namespace Body = OccRules::Body;

	GetCapsuleComponent()->InitCapsuleSize(static_cast<float>(Body::Radius), static_cast<float>(Body::Height * 0.5));

	Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
	Camera->SetupAttachment(GetCapsuleComponent());
	Camera->SetRelativeLocation(FVector(0.0, 0.0, Body::EyeHeight - Body::Height * 0.5));
	Camera->bUsePawnControlRotation = true;
	Camera->SetFieldOfView(80.0f);

	bUseControllerRotationYaw = true;

	UCharacterMovementComponent* Movement = GetCharacterMovement();
	Movement->MaxWalkSpeed = static_cast<float>(Body::WalkSpeed);
	Movement->MaxStepHeight = static_cast<float>(Body::StepHeight);
	Movement->MaxAcceleration = 700.0f;
	Movement->BrakingDecelerationWalking = 700.0f;
	Movement->JumpZVelocity = 0.0f;
}

void AOccPlayerCharacter::Walk(const FVector2D& Input)
{
	const FRotator Facing(0.0, GetControlRotation().Yaw, 0.0);
	const FRotationMatrix Axes(Facing);
	AddMovementInput(Axes.GetUnitAxis(EAxis::X), static_cast<float>(Input.Y));
	AddMovementInput(Axes.GetUnitAxis(EAxis::Y), static_cast<float>(Input.X));
}
