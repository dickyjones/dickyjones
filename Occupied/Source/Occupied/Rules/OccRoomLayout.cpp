#include "Rules/OccRoomLayout.h"

#include "Rules/OccBody.h"
#include "Rules/OccJson.h"

#include <algorithm>
#include <cmath>
#include <set>

namespace OccRules
{
	namespace RoomLayoutPrivate
	{
		constexpr double CellSize = 5.0;
		constexpr double MaxRoomSize = 10000.0;

		bool ReadPoint(const FJson& Value, FPoint& Out)
		{
			const std::vector<FJson>& Items = Value.Items();
			if (Items.size() != 3 || !Items[0].IsNumber() || !Items[1].IsNumber() || !Items[2].IsNumber())
			{
				return false;
			}
			Out.X = Items[0].AsNumber();
			Out.Y = Items[1].AsNumber();
			Out.Z = Items[2].AsNumber();
			return true;
		}

		/** Does the box block a standing player whose feet are at FloorZ? */
		bool BlocksBody(const FRoomBox& Box, double X, double Y, double FloorZ)
		{
			if (Box.Max.Z <= FloorZ + Body::StepHeight || Box.Min.Z >= FloorZ + Body::Height)
			{
				return false;
			}
			const double AwayX = X - std::clamp(X, Box.Min.X, Box.Max.X);
			const double AwayY = Y - std::clamp(Y, Box.Min.Y, Box.Max.Y);
			return AwayX * AwayX + AwayY * AwayY < Body::Radius * Body::Radius;
		}

		bool HasFloor(const FRoomLayout& Room, double X, double Y, double FloorZ)
		{
			return std::any_of(Room.Boxes.begin(), Room.Boxes.end(), [&](const FRoomBox& Box)
			{
				return X >= Box.Min.X && X <= Box.Max.X && Y >= Box.Min.Y && Y <= Box.Max.Y
					&& std::abs(Box.Max.Z - FloorZ) < 1.0;
			});
		}

		bool IsBlocked(const FRoomLayout& Room, double X, double Y, double FloorZ)
		{
			return std::any_of(Room.Boxes.begin(), Room.Boxes.end(), [&](const FRoomBox& Box)
			{
				return BlocksBody(Box, X, Y, FloorZ);
			});
		}
	}

	bool FRoomLayout::Load(const std::string& Text, FRoomLayout& Out, std::string& Error)
	{
		using namespace RoomLayoutPrivate;

		Out = FRoomLayout();
		FJson Root;
		if (!FJson::Parse(Text, Root, Error))
		{
			return false;
		}
		Out.Id = Root["id"].AsString();
		for (const FJson& Item : Root["boxes"].Items())
		{
			FRoomBox Box;
			Box.Name = Item["name"].AsString();
			Box.Shade = Item["shade"].AsNumber(0.5);
			if (!ReadPoint(Item["min"], Box.Min) || !ReadPoint(Item["max"], Box.Max))
			{
				Error = "box \"" + Box.Name + "\" needs min and max, three numbers each";
				return false;
			}
			Out.Boxes.push_back(Box);
		}
		for (const FJson& Item : Root["lights"].Items())
		{
			FRoomLight Light;
			Light.Name = Item["name"].AsString();
			Light.Lumens = Item["lumens"].AsNumber(Light.Lumens);
			Light.Kelvin = Item["kelvin"].AsNumber(Light.Kelvin);
			if (!ReadPoint(Item["at"], Light.At))
			{
				Error = "light \"" + Light.Name + "\" needs \"at\", three numbers";
				return false;
			}
			Out.Lights.push_back(Light);
		}
		for (const FJson& Item : Root["mustReach"].Items())
		{
			FRoomSpot Spot;
			Spot.Name = Item["name"].AsString();
			if (!ReadPoint(Item["at"], Spot.At))
			{
				Error = "mustReach \"" + Spot.Name + "\" needs \"at\", three numbers";
				return false;
			}
			Out.MustReach.push_back(Spot);
		}
		if (!ReadPoint(Root["spawn"]["at"], Out.SpawnFeet))
		{
			Error = "the room needs spawn.at, three numbers";
			return false;
		}
		Out.SpawnYaw = Root["spawn"]["yaw"].AsNumber();
		return true;
	}

	std::vector<std::string> FRoomLayout::FindProblems() const
	{
		using namespace RoomLayoutPrivate;

		std::vector<std::string> Problems;
		if (Id.empty())
		{
			Problems.push_back("the room has no id");
		}
		if (Boxes.empty())
		{
			Problems.push_back("the room has no boxes");
			return Problems;
		}

		std::set<std::string> Names;
		FPoint Low = Boxes.front().Min;
		FPoint High = Boxes.front().Max;
		for (const FRoomBox& Box : Boxes)
		{
			if (Box.Name.empty() || !Names.insert(Box.Name).second)
			{
				Problems.push_back("box name \"" + Box.Name + "\" is empty or used twice");
			}
			if (Box.Min.X >= Box.Max.X || Box.Min.Y >= Box.Max.Y || Box.Min.Z >= Box.Max.Z)
			{
				Problems.push_back("box \"" + Box.Name + "\" has no volume: min must be below max on every axis");
			}
			Low.X = std::min(Low.X, Box.Min.X);
			Low.Y = std::min(Low.Y, Box.Min.Y);
			High.X = std::max(High.X, Box.Max.X);
			High.Y = std::max(High.Y, Box.Max.Y);
		}
		if (Lights.empty())
		{
			Problems.push_back("the room has no lights");
		}
		for (const FRoomLight& Light : Lights)
		{
			for (const FRoomBox& Box : Boxes)
			{
				if (Light.At.X >= Box.Min.X && Light.At.X <= Box.Max.X && Light.At.Y >= Box.Min.Y
					&& Light.At.Y <= Box.Max.Y && Light.At.Z >= Box.Min.Z && Light.At.Z <= Box.Max.Z)
				{
					Problems.push_back("light \"" + Light.Name + "\" is buried inside \"" + Box.Name + "\"");
				}
			}
		}
		if (High.X - Low.X > MaxRoomSize || High.Y - Low.Y > MaxRoomSize)
		{
			Problems.push_back("the room is over 100 metres wide");
		}
		if (!Problems.empty())
		{
			return Problems;
		}

		const double FloorZ = SpawnFeet.Z;
		if (!HasFloor(*this, SpawnFeet.X, SpawnFeet.Y, FloorZ))
		{
			Problems.push_back("there is no floor under the spawn point");
			return Problems;
		}
		if (IsBlocked(*this, SpawnFeet.X, SpawnFeet.Y, FloorZ))
		{
			Problems.push_back("the player spawns inside something");
			return Problems;
		}

		// Walk outwards from the spawn point on a 5 cm grid, one body width at a time.
		const int Columns = static_cast<int>((High.X - Low.X) / CellSize) + 1;
		const int Rows = static_cast<int>((High.Y - Low.Y) / CellSize) + 1;
		const auto CellOf = [&](double X, double Y)
		{
			const int Column = std::clamp(static_cast<int>(std::lround((X - Low.X) / CellSize)), 0, Columns - 1);
			const int Row = std::clamp(static_cast<int>(std::lround((Y - Low.Y) / CellSize)), 0, Rows - 1);
			return Row * Columns + Column;
		};
		std::vector<bool> Reached(static_cast<size_t>(Columns) * static_cast<size_t>(Rows), false);
		std::vector<int> Open{CellOf(SpawnFeet.X, SpawnFeet.Y)};
		Reached[static_cast<size_t>(Open.front())] = true;
		while (!Open.empty())
		{
			const int Cell = Open.back();
			Open.pop_back();
			const int Column = Cell % Columns;
			const int Row = Cell / Columns;
			const double X = Low.X + Column * CellSize;
			const double Y = Low.Y + Row * CellSize;
			if (Column == 0 || Row == 0 || Column == Columns - 1 || Row == Rows - 1 || !HasFloor(*this, X, Y, FloorZ))
			{
				Problems.push_back("the player can walk off the edge near X " + std::to_string(std::lround(X))
					+ ", Y " + std::to_string(std::lround(Y)));
				return Problems;
			}
			const int Steps[4][2] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};
			for (const auto& Step : Steps)
			{
				const int Next = (Row + Step[1]) * Columns + Column + Step[0];
				if (!Reached[static_cast<size_t>(Next)]
					&& !IsBlocked(*this, X + Step[0] * CellSize, Y + Step[1] * CellSize, FloorZ))
				{
					Reached[static_cast<size_t>(Next)] = true;
					Open.push_back(Next);
				}
			}
		}
		for (const FRoomSpot& Spot : MustReach)
		{
			const bool bInside = Spot.At.X >= Low.X && Spot.At.X <= High.X && Spot.At.Y >= Low.Y && Spot.At.Y <= High.Y;
			if (!bInside || !Reached[static_cast<size_t>(CellOf(Spot.At.X, Spot.At.Y))])
			{
				Problems.push_back("the player cannot walk to \"" + Spot.Name + "\"");
			}
		}
		return Problems;
	}
}
