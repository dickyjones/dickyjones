// Desktop tests for everything that does not need Unreal. Run with Tests/run_tests.sh.
#include "Rules/OccInputMap.h"
#include "Rules/OccJson.h"
#include "Rules/OccRoomLayout.h"

#include <algorithm>
#include <cstdio>
#include <fstream>
#include <iterator>
#include <string>
#include <vector>

using namespace OccRules;

namespace
{
	int Checks = 0;
	int Failures = 0;

	void Expect(bool bPassed, const std::string& What)
	{
		++Checks;
		if (!bPassed)
		{
			++Failures;
			std::printf("  FAILED: %s\n", What.c_str());
		}
	}

	std::string ReadFile(const std::string& Path)
	{
		std::ifstream File(std::string(OCC_PROJECT_DIR) + "/" + Path, std::ios::binary);
		Expect(File.good(), "can open " + Path);
		return std::string(std::istreambuf_iterator<char>(File), std::istreambuf_iterator<char>());
	}

	FJson ReadJson(const std::string& Path)
	{
		FJson Root;
		std::string Error;
		Expect(FJson::Parse(ReadFile(Path), Root, Error), Path + " parses: " + Error);
		return Root;
	}

	bool Mentions(const std::vector<std::string>& Problems, const std::string& Words)
	{
		return std::any_of(Problems.begin(), Problems.end(),
			[&](const std::string& Problem) { return Problem.find(Words) != std::string::npos; });
	}

	std::string Join(const std::vector<std::string>& Lines)
	{
		std::string Out;
		for (const std::string& Line : Lines)
		{
			Out += Line + "; ";
		}
		return Out;
	}

	/** Days since 1970-01-01, or -1 for a date that does not exist. */
	int DayNumber(const std::string& Date)
	{
		int Year = 0;
		int Month = 0;
		int Day = 0;
		if (std::sscanf(Date.c_str(), "%d-%d-%d", &Year, &Month, &Day) != 3 || Month < 1 || Month > 12 || Day < 1)
		{
			return -1;
		}
		const auto bLeap = [](int Y) { return (Y % 4 == 0 && Y % 100 != 0) || Y % 400 == 0; };
		int Lengths[12] = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31};
		Lengths[1] += bLeap(Year) ? 1 : 0;
		if (Day > Lengths[Month - 1])
		{
			return -1;
		}
		int Total = Day - 1;
		for (int Y = 1970; Y < Year; ++Y)
		{
			Total += bLeap(Y) ? 366 : 365;
		}
		for (int M = 0; M < Month - 1; ++M)
		{
			Total += Lengths[M];
		}
		return Total;
	}

	std::string Weekday(const std::string& Date)
	{
		const char* Names[7] = {"Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed"};
		const int Number = DayNumber(Date);
		return Number < 0 ? "invalid" : Names[Number % 7];
	}

	void TestJson()
	{
		FJson Root;
		std::string Error;
		Expect(FJson::Parse("{\"a\": [1, -2.5e1, true, null], \"b\": \"x\\n\\u00e9\"}", Root, Error), "valid JSON parses");
		Expect(Root["a"].Items().size() == 4 && Root["a"].Items()[1].AsNumber() == -25.0, "numbers are read");
		Expect(Root["b"].AsString() == "x\n\xC3\xA9", "escapes become UTF-8");
		Expect(!Root.Has("c") && Root["c"]["d"].Kind() == FJson::EKind::Null, "missing fields are null");
		Expect(FJson::Parse("\"\\ud83d\\udcde\"", Root, Error) && Root.AsString() == "\xF0\x9F\x93\x9E", "surrogate pairs");
		Expect(FJson::Parse("\xEF\xBB\xBF{}", Root, Error), "a Windows byte order mark is ignored");

		const char* Bad[] = {"", "{", "[1,]", "{\"a\":1,}", "{\"a\" 1}", "{\"a\":1,\"a\":2}", "1 2", "\"abc", "1.2.3",
			"-", "nul", "\"\\q\"", "\"\\ud800\"", "\"a\nb\"", "{a:1}"};
		for (const char* Text : Bad)
		{
			Expect(!FJson::Parse(Text, Root, Error) && !Error.empty(), std::string("rejects: ") + Text);
		}
		Expect(!FJson::Parse(std::string(100000, '['), Root, Error), "very deep nesting is refused, not a crash");
		FJson::Parse("{\n\"a\": 1,\n\"b\": oops\n}", Root, Error);
		Expect(Error.find("line 3") == 0, "errors name the line: " + Error);
	}

	FRoomLayout GreyRoom()
	{
		FRoomLayout Room;
		std::string Error;
		Expect(FRoomLayout::Load(ReadFile("Content/Data/rooms/grey_room.json"), Room, Error), "grey room loads: " + Error);
		return Room;
	}

	FRoomBox& Box(FRoomLayout& Room, const std::string& Name)
	{
		static FRoomBox None;
		for (FRoomBox& Candidate : Room.Boxes)
		{
			if (Candidate.Name == Name)
			{
				return Candidate;
			}
		}
		Expect(false, "the grey room has a box called " + Name);
		return None;
	}

	void TestRooms()
	{
		const std::vector<std::string> Problems = GreyRoom().FindProblems();
		Expect(Problems.empty(), "the grey room can be walked: " + Join(Problems));

		// Break the room on purpose. Each break has to be noticed.
		FRoomLayout Room = GreyRoom();
		Box(Room, "wall_front_right").Min.Y = 215;
		Expect(Mentions(Room.FindProblems(), "cannot walk to \"end of the hall\""), "a doorway too narrow for the player");

		Room = GreyRoom();
		Box(Room, "wall_over_doorway").Min.Z = 150;
		Expect(Mentions(Room.FindProblems(), "cannot walk to \"end of the hall\""), "a doorway too low for the player");

		Room = GreyRoom();
		Box(Room, "hall_wall_end").Min.Y = 230;
		Expect(Mentions(Room.FindProblems(), "walk off the edge"), "a hole in the outside wall");

		Room = GreyRoom();
		Box(Room, "floor").Max.X = 600;
		Expect(Mentions(Room.FindProblems(), "walk off the edge"), "a missing piece of floor");

		Room = GreyRoom();
		Room.SpawnFeet = {270, 280, 0};
		Expect(Mentions(Room.FindProblems(), "spawns inside"), "a spawn point inside the table");

		Room = GreyRoom();
		Room.SpawnFeet.Z = 50;
		Expect(Mentions(Room.FindProblems(), "no floor"), "a spawn point in mid air");

		Room = GreyRoom();
		std::swap(Box(Room, "table").Min, Box(Room, "table").Max);
		Expect(Mentions(Room.FindProblems(), "no volume"), "a box turned inside out");

		Room = GreyRoom();
		Room.Lights.front().At = Box(Room, "ceiling").Min;
		Expect(Mentions(Room.FindProblems(), "buried"), "a light inside a solid");

		Room = GreyRoom();
		Box(Room, "table").Name = "counter";
		Expect(Mentions(Room.FindProblems(), "used twice"), "two boxes with one name");

		std::string Error;
		Expect(!FRoomLayout::Load("{\"boxes\":[{\"name\":\"x\",\"min\":[0,0],\"max\":[1,1,1]}]}", Room, Error), "a box missing a number");
		Expect(!FRoomLayout::Load("{}", Room, Error), "a room with no spawn");
	}

	void TestInput()
	{
		FInputMap Map;
		std::string Error;
		const std::string Text = ReadFile("Content/Data/input_bindings.json");
		Expect(FInputMap::Load(Text, Map, Error), "bindings load: " + Error);
		Expect(Map.FindProblems().empty(), "bindings are complete: " + Join(Map.FindProblems()));

		const auto Remap = [&](const std::string& From, const std::string& To)
		{
			std::string Edited = Text;
			const size_t At = Edited.find("\"" + From + "\"");
			Expect(At != std::string::npos, "bindings contain " + From);
			Edited.replace(At, From.size() + 2, "\"" + To + "\"");
			FInputMap Result;
			Expect(FInputMap::Load(Edited, Result, Error), "remapped bindings load: " + Error);
			return Result.FindProblems();
		};
		Expect(Remap("W", "I").empty(), "a key can be remapped by editing the file");
		Expect(Mentions(Remap("W", "Escape"), "used by both"), "one key on two actions");
		Expect(Mentions(Remap("Gamepad_Left2D", "Home"), "Move cannot be done with a gamepad"), "an action lost from the gamepad");
		Expect(Mentions(Remap("Menu", "Mnu"), "Menu is missing"), "a misspelt action");
		Expect(!FInputMap::Load("{\"actions\":[{\"id\":\"Move\",\"type\":\"axis\",\"bindings\":[{\"key\":\"W\",\"y\":0.5}]}]}", Map, Error),
			"a half push is refused");
	}

	void TestCaseFacts()
	{
		const FJson Dates = ReadJson("Tests/facts/case_dates.json");
		Expect(Dates["events"].Items().size() == 16, "all public dates are present");
		int Previous = 0;
		for (const FJson& Event : Dates["events"].Items())
		{
			const std::string& Date = Event["date"].AsString();
			Expect(Weekday(Date) == Event["weekday"].AsString(), Event["id"].AsString() + ": " + Date + " is a " + Weekday(Date));
			Expect(DayNumber(Date) > Previous, Event["id"].AsString() + " is in date order");
			Previous = DayNumber(Date);
		}

		const FJson Tank = ReadJson("Tests/facts/voss_tank.json");
		const FJson& Delivery = Tank["delivery"];
		const double Delivered = (Delivery["after"].AsNumber() - Delivery["before"].AsNumber()) / 100.0 * Tank["tankGallons"].AsNumber();
		Expect(static_cast<int>(Delivered + 0.5) == static_cast<int>(Delivery["gallons"].AsNumber()), "the delivery matches the gauge");

		const auto GaugeOn = [&](int Day, bool bHerHabits)
		{
			double Percent = Delivery["after"].AsNumber();
			for (const FJson& Period : Tank["burnPeriods"].Items())
			{
				const int From = DayNumber(Period["from"].AsString());
				const int To = std::min(Day, DayNumber(Period["to"].AsString()));
				Percent -= std::max(0, To - From) * (bHerHabits ? 1.0 : Period["percentPerDay"].AsNumber());
			}
			return Percent;
		};
		Expect(Tank["readings"].Items().size() == 13, "all tank readings are present");
		for (const FJson& Reading : Tank["readings"].Items())
		{
			const std::string& Date = Reading["date"].AsString();
			Expect(GaugeOn(DayNumber(Date), false) == Reading["percent"].AsNumber(), "the tank reading on " + Date);
		}
		const FJson& Expected = Tank["expectedWithHerHabits"];
		Expect(GaugeOn(DayNumber(Expected["date"].AsString()), true) == Expected["percent"].AsNumber(), "what the tank should have read");
	}
}

int main()
{
	const struct { const char* Name; void (*Run)(); } Suites[] = {
		{"JSON", TestJson}, {"Rooms", TestRooms}, {"Input", TestInput}, {"Case facts", TestCaseFacts}};
	for (const auto& Suite : Suites)
	{
		const int Before = Failures;
		Suite.Run();
		std::printf("%-12s %s\n", Suite.Name, Failures == Before ? "ok" : "FAILED");
	}
	std::printf("%d checks, %d failed\n", Checks, Failures);
	return Failures == 0 ? 0 : 1;
}
