// Which keys do what, read from Content/Data/input_bindings.json.
#pragma once

#include <string>
#include <vector>

namespace OccRules
{
	struct FKeyBinding
	{
		/** Unreal's name for the key, for example "W" or "Gamepad_Left2D". */
		std::string Key;
		/** For a button that pushes a direction: exactly one of these is 1 or -1. Both 0 for a stick or mouse. */
		int X = 0;
		int Y = 0;
		double DeadZone = 0.0;

		bool IsGamepad() const { return Key.compare(0, 8, "Gamepad_") == 0; }
	};

	struct FInputActionDef
	{
		std::string Id;
		/** True for a direction such as Move. False for a button. */
		bool bAxis = false;
		std::vector<FKeyBinding> Bindings;
	};

	struct FInputMap
	{
		std::vector<FInputActionDef> Actions;

		static bool Load(const std::string& Text, FInputMap& Out, std::string& Error);

		const FInputActionDef* Find(const std::string& Id) const;

		/** Missing actions, a key used twice, or an action one of the two devices cannot perform. */
		std::vector<std::string> FindProblems() const;
	};
}
