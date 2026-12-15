#include "CoreMinimal.h"
#include "HAL/LowLevelMemTracker.h"

#if PLATFORM_MAC && !WITH_EDITOR && ENABLE_LOW_LEVEL_MEM_TRACKER && IS_MONOLITHIC
#include "Mac/MacSystemIncludes.h"
#include "Misc/CommandLine.h"
#include "Trace/Trace.h"
#include <crt_externs.h>

// In 5.9 the Development runtime starts with LLM live. Normally the game
// thread disables it in PreInit. AppKit can be between PushTag and PopTag
// on the main thread at that point, even when using the ANSI allocator.
// Make the same decision on the main thread before applicationDidFinishLaunching
// starts the game thread. Leave explicit profiling sessions to the engine.
__attribute__((constructor))
static void RegisterMacMemoryStartup()
{
    @autoreleasepool
    {
        [[NSNotificationCenter defaultCenter]
            addObserverForName:NSApplicationWillFinishLaunchingNotification
            object:nil queue:nil usingBlock:^(NSNotification*)
        {
            const bool bTemporary = !FCommandLine::IsInitialized();
            const FString Args = bTemporary
                ? FCommandLine::BuildFromArgV("", *_NSGetArgc(), *_NSGetArgv(), "-installed")
                : FString(FCommandLine::Get());
            if (FParse::Param(*Args, TEXT("LLM")) || FParse::Param(*Args, TEXT("LLMCSV")) ||
                Args.Contains(TEXT("-trace=")) || Args.Contains(TEXT("/trace="))) return;

            // LLM publishes CSV metadata. The profiler reads the command line
            // on first use, so give it the process arguments for this call.
            // LaunchMac will install the final command line (including files
            // opened through Finder) in the normal way on the game thread.
            if (bTemporary && !FCommandLine::Set(*Args))
            {
                FCommandLine::Reset();
                return;
            }
            // Before Trace::Initialize all channels default to on. Match its
            // normal no-tracing state for the one channel that forces LLM on.
            UE::Trace::ToggleChannel(TEXT("MemTag"), false);
            FLowLevelMemTracker::Get().ProcessCommandLine(FCommandLine::Get());
            if (bTemporary) FCommandLine::Reset();
            if (!FLowLevelMemTracker::IsEnabled())
                fprintf(stderr, "Uninsurable Mac memory startup completed before game thread\n");
        }];
    }
}
#endif
