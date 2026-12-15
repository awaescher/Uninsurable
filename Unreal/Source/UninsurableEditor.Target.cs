using UnrealBuildTool;

public class UninsurableEditorTarget : TargetRules
{
    public UninsurableEditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("Uninsurable");
    }
}
