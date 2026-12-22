using UnrealBuildTool;

public class OccupiedEditorTarget : TargetRules
{
	public OccupiedEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		// "Latest" follows whichever engine version is installed on the machine.
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("Occupied");
	}
}
