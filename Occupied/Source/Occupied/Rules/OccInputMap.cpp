#include "Rules/OccInputMap.h"

#include "Rules/OccJson.h"

#include <map>

namespace OccRules
{
	namespace InputMapPrivate
	{
		/** Leaves Out at 0 when the field is absent. */
		bool ReadDirection(const FJson& Value, int& Out)
		{
			if (Value.Kind() == FJson::EKind::Null)
			{
				return true;
			}
			Out = Value.AsNumber() > 0.0 ? 1 : -1;
			return Value.AsNumber() == 1.0 || Value.AsNumber() == -1.0;
		}
	}

	bool FInputMap::Load(const std::string& Text, FInputMap& Out, std::string& Error)
	{
		using namespace InputMapPrivate;

		Out = FInputMap();
		FJson Root;
		if (!FJson::Parse(Text, Root, Error))
		{
			return false;
		}
		for (const FJson& Item : Root["actions"].Items())
		{
			FInputActionDef Action;
			Action.Id = Item["id"].AsString();
			const std::string& Type = Item["type"].AsString();
			if (Type != "axis" && Type != "button")
			{
				Error = "action \"" + Action.Id + "\" needs a type of axis or button";
				return false;
			}
			Action.bAxis = Type == "axis";
			for (const FJson& KeyItem : Item["bindings"].Items())
			{
				FKeyBinding Binding;
				Binding.Key = KeyItem["key"].AsString();
				if (!ReadDirection(KeyItem["x"], Binding.X) || !ReadDirection(KeyItem["y"], Binding.Y))
				{
					Error = Action.Id + ": x and y for \"" + Binding.Key + "\" can only be 1 or -1";
					return false;
				}
				Binding.DeadZone = KeyItem["deadZone"].AsNumber();
				Action.Bindings.push_back(Binding);
			}
			Out.Actions.push_back(Action);
		}
		return true;
	}

	const FInputActionDef* FInputMap::Find(const std::string& Id) const
	{
		for (const FInputActionDef& Action : Actions)
		{
			if (Action.Id == Id)
			{
				return &Action;
			}
		}
		return nullptr;
	}

	std::vector<std::string> FInputMap::FindProblems() const
	{
		std::vector<std::string> Problems;
		const struct { const char* Id; bool bAxis; } Needed[] = {
			{"Move", true}, {"LookMouse", true}, {"LookStick", true}, {"Menu", false}};
		for (const auto& Want : Needed)
		{
			const FInputActionDef* Action = Find(Want.Id);
			if (Action == nullptr || Action->bAxis != Want.bAxis)
			{
				Problems.push_back(std::string("the action ") + Want.Id + " is missing or has the wrong type");
			}
		}

		std::map<std::string, std::string> Owners;
		for (const FInputActionDef& Action : Actions)
		{
			bool bDesk = false;
			bool bPad = false;
			for (const FKeyBinding& Binding : Action.Bindings)
			{
				(Binding.IsGamepad() ? bPad : bDesk) = true;
				if (Binding.Key.empty())
				{
					Problems.push_back(Action.Id + " has a binding with no key");
				}
				else if (!Owners.emplace(Binding.Key, Action.Id).second)
				{
					Problems.push_back(Binding.Key + " is used by both " + Owners[Binding.Key] + " and " + Action.Id);
				}
				const bool bPushesX = Binding.X != 0;
				const bool bPushesY = Binding.Y != 0;
				if ((bPushesX && bPushesY) || ((bPushesX || bPushesY) && !Action.bAxis))
				{
					Problems.push_back(Action.Id + ": " + Binding.Key + " can push one direction only, and only on an axis action");
				}
				if (Binding.DeadZone < 0.0 || Binding.DeadZone >= 1.0)
				{
					Problems.push_back(Action.Id + ": the dead zone for " + Binding.Key + " must be from 0 up to 1");
				}
			}
			// Looking is split in two because a mouse reports distance and a stick reports speed.
			const bool bNeedsDesk = Action.Id != "LookStick";
			const bool bNeedsPad = Action.Id != "LookMouse";
			if (bNeedsDesk && !bDesk)
			{
				Problems.push_back(Action.Id + " cannot be done with keyboard and mouse");
			}
			if (bNeedsPad && !bPad)
			{
				Problems.push_back(Action.Id + " cannot be done with a gamepad");
			}
		}
		return Problems;
	}
}
