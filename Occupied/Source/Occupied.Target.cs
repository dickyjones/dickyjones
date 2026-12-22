using UnrealBuildTool;

public class OccupiedTarget : TargetRules
{
	public OccupiedTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		// "Latest" follows whichever engine version is installed on the machine.
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("Occupied");
	}
}
