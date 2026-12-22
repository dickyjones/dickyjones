#include "World/OccGreyboxRoom.h"

#include "Components/PointLightComponent.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "Occupied.h"
#include "Rules/OccRoomLayout.h"
#include "UObject/ConstructorHelpers.h"
#include "World/OccDataFiles.h"

namespace OccGreyboxRoomPrivate
{
	// The engine's cube is one metre on each side with its origin in the middle.
	constexpr double CubeSize = 100.0;

	FVector ToVector(const OccRules::FPoint& Point)
	{
		return FVector(Point.X, Point.Y, Point.Z);
	}
}

AOccGreyboxRoom::AOccGreyboxRoom()
{
	RootComponent = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));

	static ConstructorHelpers::FObjectFinder<UStaticMesh> Cube(TEXT("/Engine/BasicShapes/Cube.Cube"));
	static ConstructorHelpers::FObjectFinder<UMaterialInterface> Plain(TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	BlockMesh = Cube.Object;
	BlockMaterial = Plain.Object;
}

bool AOccGreyboxRoom::Build(const FString& RoomId)
{
	using namespace OccGreyboxRoomPrivate;

	const FString File = FString::Printf(TEXT("rooms/%s.json"), *RoomId);
	std::string Text;
	if (!OccDataFiles::Read(File, Text))
	{
		return false;
	}
	OccRules::FRoomLayout Layout;
	std::string Error;
	if (!OccRules::FRoomLayout::Load(Text, Layout, Error))
	{
		OccDataFiles::Report(File, Error);
		return false;
	}
	// Built even with problems, so they can be seen and not only read about.
	OccDataFiles::Report(File, Layout.FindProblems());

	for (const OccRules::FRoomBox& Box : Layout.Boxes)
	{
		AddBox(UTF8_TO_TCHAR(Box.Name.c_str()), ToVector(Box.Min), ToVector(Box.Max), static_cast<float>(Box.Shade));
	}
	for (const OccRules::FRoomLight& Light : Layout.Lights)
	{
		AddLight(ToVector(Light.At), static_cast<float>(Light.Lumens), static_cast<float>(Light.Kelvin));
	}
	SpawnFeet = FTransform(FRotator(0.0, Layout.SpawnYaw, 0.0), ToVector(Layout.SpawnFeet));
	UE_LOG(LogOccupied, Display, TEXT("Built %s: %d boxes, %d lights"), *RoomId,
		static_cast<int32>(Layout.Boxes.size()), static_cast<int32>(Layout.Lights.size()));
	return true;
}

void AOccGreyboxRoom::AddBox(const FString& Name, const FVector& Min, const FVector& Max, float Shade)
{
	const FName ComponentName = MakeUniqueObjectName(this, UStaticMeshComponent::StaticClass(), FName(*Name));
	UStaticMeshComponent* Block = NewObject<UStaticMeshComponent>(this, ComponentName);
	Block->SetMobility(EComponentMobility::Movable);
	Block->SetStaticMesh(BlockMesh);
	Block->SetCollisionProfileName(TEXT("BlockAll"));
	Block->SetupAttachment(RootComponent);
	Block->SetRelativeLocation((Min + Max) * 0.5);
	Block->SetRelativeScale3D((Max - Min) / OccGreyboxRoomPrivate::CubeSize);
	Block->RegisterComponent();
	AddInstanceComponent(Block);

	if (UMaterialInstanceDynamic* Paint = Block->CreateDynamicMaterialInstance(0, BlockMaterial))
	{
		Paint->SetVectorParameterValue(TEXT("Color"), FLinearColor(Shade, Shade, Shade));
	}
}

void AOccGreyboxRoom::AddLight(const FVector& Location, float Lumens, float Kelvin)
{
	UPointLightComponent* Bulb = NewObject<UPointLightComponent>(this);
	Bulb->SetMobility(EComponentMobility::Movable);
	Bulb->SetupAttachment(RootComponent);
	Bulb->SetRelativeLocation(Location);
	Bulb->SetIntensityUnits(ELightUnits::Lumens);
	Bulb->SetIntensity(Lumens);
	Bulb->SetUseTemperature(true);
	Bulb->SetTemperature(Kelvin);
	Bulb->SetAttenuationRadius(1200.0f);
	Bulb->SetSourceRadius(3.0f);
	Bulb->RegisterComponent();
	AddInstanceComponent(Bulb);
}
