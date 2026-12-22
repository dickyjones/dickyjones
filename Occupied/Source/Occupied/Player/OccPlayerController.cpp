#include "Player/OccPlayerController.h"

#include "Engine/GameViewportClient.h"
#include "Engine/LocalPlayer.h"
#include "Engine/World.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "InputAction.h"
#include "InputActionValue.h"
#include "InputCoreTypes.h"
#include "InputMappingContext.h"
#include "InputModifiers.h"
#include "Kismet/KismetSystemLibrary.h"
#include "Occupied.h"
#include "Player/OccPlayerCharacter.h"
#include "Rules/OccInputMap.h"
#include "UI/SOccMenu.h"
#include "World/OccDataFiles.h"

void AOccPlayerController::BeginPlay()
{
	Super::BeginPlay();
	if (IsLocalController())
	{
		OpenMenu();
	}
}

void AOccPlayerController::EndPlay(const EEndPlayReason::Type EndPlayReason)
{
	RemoveMenuWidget();
	Super::EndPlay(EndPlayReason);
}

void AOccPlayerController::SetupInputComponent()
{
	Super::SetupInputComponent();
	LoadBindings();

	if (UEnhancedInputLocalPlayerSubsystem* Subsystem =
		ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(GetLocalPlayer()))
	{
		Subsystem->AddMappingContext(Bindings, 0);
	}

	UEnhancedInputComponent* Input = Cast<UEnhancedInputComponent>(InputComponent);
	if (!Input)
	{
		UE_LOG(LogOccupied, Error, TEXT("Enhanced Input is not active. Check Config/DefaultInput.ini."));
		return;
	}
	if (const UInputAction* Move = Actions.FindRef(TEXT("Move")))
	{
		Input->BindAction(Move, ETriggerEvent::Triggered, this, &AOccPlayerController::OnMove);
	}
	if (const UInputAction* LookMouse = Actions.FindRef(TEXT("LookMouse")))
	{
		Input->BindAction(LookMouse, ETriggerEvent::Triggered, this, &AOccPlayerController::OnLookMouse);
	}
	if (const UInputAction* LookStick = Actions.FindRef(TEXT("LookStick")))
	{
		Input->BindAction(LookStick, ETriggerEvent::Triggered, this, &AOccPlayerController::OnLookStick);
	}
	if (const UInputAction* Menu = Actions.FindRef(TEXT("Menu")))
	{
		Input->BindAction(Menu, ETriggerEvent::Started, this, &AOccPlayerController::OnMenu);
	}
}

void AOccPlayerController::LoadBindings()
{
	const FString File = TEXT("input_bindings.json");
	Bindings = NewObject<UInputMappingContext>(this);
	Actions.Reset();

	std::string Text;
	if (!OccDataFiles::Read(File, Text))
	{
		return;
	}
	OccRules::FInputMap Map;
	std::string Error;
	if (!OccRules::FInputMap::Load(Text, Map, Error))
	{
		OccDataFiles::Report(File, Error);
		return;
	}
	OccDataFiles::Report(File, Map.FindProblems());

	for (const OccRules::FInputActionDef& Definition : Map.Actions)
	{
		UInputAction* Action = NewObject<UInputAction>(this);
		Action->ValueType = Definition.bAxis ? EInputActionValueType::Axis2D : EInputActionValueType::Boolean;
		Actions.Add(FName(UTF8_TO_TCHAR(Definition.Id.c_str())), Action);

		for (const OccRules::FKeyBinding& Binding : Definition.Bindings)
		{
			const FKey Key{FName(UTF8_TO_TCHAR(Binding.Key.c_str()))};
			if (!Key.IsValid())
			{
				OccDataFiles::Report(File, Binding.Key + " is not a key Unreal knows");
				continue;
			}
			FEnhancedActionKeyMapping& Mapping = Bindings->MapKey(Action, Key);
			// A button always pushes +X. Swap it onto Y, or flip it, to get the wanted direction.
			if (Binding.Y != 0)
			{
				Mapping.Modifiers.Add(NewObject<UInputModifierSwizzleAxis>(Bindings.Get()));
			}
			if (Binding.X < 0 || Binding.Y < 0)
			{
				Mapping.Modifiers.Add(NewObject<UInputModifierNegate>(Bindings.Get()));
			}
			if (Binding.DeadZone > 0.0)
			{
				UInputModifierDeadZone* DeadZone = NewObject<UInputModifierDeadZone>(Bindings.Get());
				DeadZone->LowerThreshold = static_cast<float>(Binding.DeadZone);
				Mapping.Modifiers.Add(DeadZone);
			}
		}
	}
}

void AOccPlayerController::OnMove(const FInputActionValue& Value)
{
	if (AOccPlayerCharacter* Skaggs = Cast<AOccPlayerCharacter>(GetPawn()))
	{
		Skaggs->Walk(Value.Get<FVector2D>());
	}
}

void AOccPlayerController::OnLookMouse(const FInputActionValue& Value)
{
	Turn(Value.Get<FVector2D>() * MouseDegreesPerCount);
}

void AOccPlayerController::OnLookStick(const FInputActionValue& Value)
{
	Turn(Value.Get<FVector2D>() * StickDegreesPerSecond * GetWorld()->GetDeltaSeconds());
}

void AOccPlayerController::Turn(const FVector2D& Degrees)
{
	FRotator View = GetControlRotation();
	View.Yaw += Degrees.X;
	View.Pitch = FMath::Clamp(FRotator::NormalizeAxis(View.Pitch) + (bInvertLook ? -Degrees.Y : Degrees.Y), -80.0, 80.0);
	View.Roll = 0.0;
	SetControlRotation(View);
}

void AOccPlayerController::OnMenu(const FInputActionValue& Value)
{
	OpenMenu();
}

void AOccPlayerController::OpenMenu()
{
	UGameViewportClient* Viewport = GetWorld()->GetGameViewport();
	if (MenuWidget.IsValid() || !Viewport)
	{
		return;
	}
	const TSharedRef<SOccMenu> Menu = SNew(SOccMenu)
		.OnWalk(FSimpleDelegate::CreateUObject(this, &AOccPlayerController::CloseMenu))
		.OnQuit(FSimpleDelegate::CreateUObject(this, &AOccPlayerController::Quit));
	MenuWidget = Menu;
	Viewport->AddViewportWidgetContent(Menu, 10);

	FInputModeUIOnly Mode;
	Mode.SetWidgetToFocus(Menu->GetFirstButton());
	SetInputMode(Mode);
	bShowMouseCursor = true;
	SetPause(true);
}

void AOccPlayerController::CloseMenu()
{
	RemoveMenuWidget();
	SetInputMode(FInputModeGameOnly());
	bShowMouseCursor = false;
	SetPause(false);
}

void AOccPlayerController::RemoveMenuWidget()
{
	const UWorld* World = GetWorld();
	UGameViewportClient* Viewport = World ? World->GetGameViewport() : nullptr;
	if (MenuWidget.IsValid() && Viewport)
	{
		Viewport->RemoveViewportWidgetContent(MenuWidget.ToSharedRef());
	}
	MenuWidget.Reset();
}

void AOccPlayerController::Quit()
{
	UKismetSystemLibrary::QuitGame(this, this, EQuitPreference::Quit, false);
}
