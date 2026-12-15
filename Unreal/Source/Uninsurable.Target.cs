using UnrealBuildTool;

public class UninsurableTarget : TargetRules
{
    public UninsurableTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("Uninsurable");
    }
}
