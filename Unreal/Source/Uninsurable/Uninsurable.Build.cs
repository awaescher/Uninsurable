using UnrealBuildTool;

public class Uninsurable : ModuleRules
{
    public Uninsurable(ReadOnlyTargetRules Target) : base(Target)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new[] { "Core", "CoreUObject", "Engine", "InputCore" });
        PrivateDependencyModuleNames.AddRange(new[] {
            "ApplicationCore", "Sockets", "Networking", "Slate", "SlateCore", "RenderCore", "RHI",
            "ProceduralMeshComponent", "MeshDescription", "StaticMeshDescription"
        });
    }
}
