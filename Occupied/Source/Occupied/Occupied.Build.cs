using UnrealBuildTool;

public class Occupied : ModuleRules
{
	public Occupied(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;

		// Lets files include "Rules/OccJson.h" and "Player/OccPlayerCharacter.h" from anywhere in the module.
		PublicIncludePaths.Add(ModuleDirectory);

		PublicDependencyModuleNames.AddRange(new[] { "Core", "CoreUObject", "Engine", "EnhancedInput" });
		PrivateDependencyModuleNames.AddRange(new[] { "InputCore", "Slate", "SlateCore" });
	}
}
