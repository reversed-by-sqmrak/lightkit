// LWKRuntimeMetrics.
#import "LWKRuntimeMetrics.h"
#import "LWKDeviceProfile.h"

#import <mach/mach.h>
#import <QuartzCore/QuartzCore.h>
#import <unistd.h>

typedef struct {
    CFTimeInterval timestamp;
    CFTimeInterval interval;
    unsigned long long residentBytes;
} LWKRuntimeMetricEntry;

static BOOL runtimeMetricsStarted;
static CFTimeInterval runtimeMetricsStartTime;
static CFTimeInterval runtimeMetricsLastCheckpointTime;
static unsigned long long runtimeMetricsInitialResidentBytes;
static unsigned int runtimeMetricsRecordedMask;
static unsigned int runtimeMetricsEmittedMask;
static LWKRuntimeMetricEntry runtimeMetricEntries[12];

unsigned long long LWKRuntimeResidentMemoryBytes(void)
{
#if defined(__arm64__)
    // arm64 uses the 64-bit basic info so resident_size covers the full address space
    task_basic_info_64_2_data_t info;
    mach_msg_type_number_t count = TASK_BASIC_INFO_64_2_COUNT;

    if (task_info(mach_task_self(), TASK_BASIC_INFO_64_2, (task_info_t)&info, &count) != KERN_SUCCESS)
        return 0;
    return (unsigned long long)info.resident_size;
#else
    task_basic_info_data_t info;
    mach_msg_type_number_t count = TASK_BASIC_INFO_COUNT;

    if (task_info(mach_task_self(), TASK_BASIC_INFO, (task_info_t)&info, &count) != KERN_SUCCESS)
        return 0;
    return (unsigned long long)info.resident_size;
#endif
}

NSString *LWKRuntimeCheckpointName(unsigned int checkpoint)
{
    switch (checkpoint) {
    case 0:
        return @"process-entry";
    case 1:
        return @"launch-configured";
    case 2:
        return @"browser-controller-created";
    case 3:
        return @"first-window-visible";
    case 4:
        return @"engine-initialization-will-start";
    case 5:
        return @"engine-initialization-did-finish";
    case 6:
        return @"repository-web-view-initialized";
    case 7:
        return @"repository-window-initialized";
    case 8:
        return @"repository-view-initialized";
    case 9:
        return @"first-document-load-will-start";
    case 10:
        return @"first-main-frame-load-finished";
    case 11:
        return @"first-smoke-test-passed";
    default:
        return @"unknown";
    }
}

void LWKRuntimeMetricsStart(void)
{
    if (runtimeMetricsStarted)
        return;

    runtimeMetricsStarted = YES;
    runtimeMetricsLastCheckpointTime = CACurrentMediaTime();
    runtimeMetricsStartTime = runtimeMetricsLastCheckpointTime;
    runtimeMetricsInitialResidentBytes = LWKRuntimeResidentMemoryBytes();
    runtimeMetricEntries[0].timestamp = runtimeMetricsStartTime;
    runtimeMetricEntries[0].residentBytes = runtimeMetricsInitialResidentBytes;
    runtimeMetricsRecordedMask |= 1;
}

void LWKRuntimeMetricsRecordCheckpoint(unsigned int checkpoint)
{
    unsigned int bit;
    CFTimeInterval now;

    if (checkpoint >= 12)
        return;
    if (!runtimeMetricsStarted)
        LWKRuntimeMetricsStart();

    bit = 1u << checkpoint;
    if ((runtimeMetricsRecordedMask & bit) != 0)
        return;

    now = CACurrentMediaTime();
    runtimeMetricEntries[checkpoint].timestamp = now;
    runtimeMetricEntries[checkpoint].interval = now - runtimeMetricsLastCheckpointTime;
    runtimeMetricEntries[checkpoint].residentBytes = LWKRuntimeResidentMemoryBytes();
    runtimeMetricsRecordedMask |= bit;
    runtimeMetricsLastCheckpointTime = now;

    if (checkpoint == 10 || checkpoint == 11)
        LWKRuntimeMetricsFlush();
}

void LWKRuntimeMetricsFlush(void)
{
    unsigned long long effectiveMemoryBytes;
    BOOL constrainedDevice;
    unsigned int checkpoint;

    if (!runtimeMetricsStarted)
        return;

    effectiveMemoryBytes = [LWKDeviceProfile effectiveMemoryBytes];
    constrainedDevice = [LWKDeviceProfile isConstrainedDevice];

    for (checkpoint = 0; checkpoint < 12; checkpoint++) {
        unsigned int bit = 1u << checkpoint;
        LWKRuntimeMetricEntry entry;
        long long residentDeltaBytes;

        if ((runtimeMetricsRecordedMask & bit) == 0)
            continue;
        if ((runtimeMetricsEmittedMask & bit) != 0)
            continue;

        entry = runtimeMetricEntries[checkpoint];
        residentDeltaBytes = (long long)(entry.residentBytes - runtimeMetricsInitialResidentBytes);
        // NSLog writes through its own timestamp prefix, the payload carries the checkpoint
        NSLog(@"[LightKit][startup] pid=%d checkpoint=%@ elapsedMs=%.1f intervalMs=%.1f residentBytes=%llu residentDeltaBytes=%lld effectiveMemoryBytes=%llu constrained=%d",
              (int)getpid(),
              LWKRuntimeCheckpointName(checkpoint),
              (entry.timestamp - runtimeMetricsStartTime) * 1000.0,
              entry.interval * 1000.0,
              entry.residentBytes,
              residentDeltaBytes,
              effectiveMemoryBytes,
              (int)constrainedDevice);
        runtimeMetricsEmittedMask |= bit;
    }
}
