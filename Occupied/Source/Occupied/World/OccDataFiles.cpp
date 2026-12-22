#include "World/OccDataFiles.h"

#include "Engine/Engine.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "Occupied.h"

bool OccDataFiles::Read(const FString& RelativePath, std::string& OutText)
{
	const FString FullPath = FPaths::ProjectContentDir() / TEXT("Data") / RelativePath;
	TArray<uint8> Bytes;
	if (!FFileHelper::LoadFileToArray(Bytes, *FullPath))
	{
		Report(RelativePath, std::string("the file is missing or cannot be read"));
		return false;
	}
	OutText.assign(reinterpret_cast<const char*>(Bytes.GetData()), static_cast<size_t>(Bytes.Num()));
	return true;
}

void OccDataFiles::Report(const FString& RelativePath, const std::string& Problem)
{
	const FString Message = FString::Printf(TEXT("%s: %s"), *RelativePath, UTF8_TO_TCHAR(Problem.c_str()));
	UE_LOG(LogOccupied, Error, TEXT("%s"), *Message);
	if (GEngine)
	{
		GEngine->AddOnScreenDebugMessage(INDEX_NONE, 60.0f, FColor::Red, Message);
	}
}

void OccDataFiles::Report(const FString& RelativePath, const std::vector<std::string>& Problems)
{
	for (const std::string& Problem : Problems)
	{
		Report(RelativePath, Problem);
	}
}
