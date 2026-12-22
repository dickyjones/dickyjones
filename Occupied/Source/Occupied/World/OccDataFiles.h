#pragma once

#include "CoreMinimal.h"

#include <string>
#include <vector>

/** Reads the JSON files in Content/Data and reports trouble where a playtester will see it. */
namespace OccDataFiles
{
	/** RelativePath is inside Content/Data, for example "rooms/grey_room.json". */
	bool Read(const FString& RelativePath, std::string& OutText);

	/** Writes to the log and shows red text on screen. */
	void Report(const FString& RelativePath, const std::string& Problem);
	void Report(const FString& RelativePath, const std::vector<std::string>& Problems);
}
