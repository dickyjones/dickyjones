// Grey-box rooms described in Content/Data/rooms. Centimetres, X forward, Y right, Z up.
#pragma once

#include <string>
#include <vector>

namespace OccRules
{
	struct FPoint
	{
		double X = 0.0;
		double Y = 0.0;
		double Z = 0.0;
	};

	struct FRoomBox
	{
		std::string Name;
		FPoint Min;
		FPoint Max;
		double Shade = 0.5;
	};

	struct FRoomLight
	{
		std::string Name;
		FPoint At;
		double Lumens = 800.0;
		double Kelvin = 2700.0;
	};

	struct FRoomSpot
	{
		std::string Name;
		FPoint At;
	};

	struct FRoomLayout
	{
		std::string Id;
		std::vector<FRoomBox> Boxes;
		std::vector<FRoomLight> Lights;
		/** Places the player has to be able to walk to. */
		std::vector<FRoomSpot> MustReach;
		FPoint SpawnFeet;
		double SpawnYaw = 0.0;

		/** Reads the file only. Call FindProblems to check that the room makes sense. */
		static bool Load(const std::string& Text, FRoomLayout& Out, std::string& Error);

		/** Plain sentences describing everything wrong with the room. Empty means it is fine. */
		std::vector<std::string> FindProblems() const;
	};
}
