// LIBDiagnostics.
#import "LIBDiagnostics.h"

#import <QuartzCore/QuartzCore.h>
#import <libkern/OSAtomic.h>
#import <pthread.h>
#import <stdlib.h>
#import <unistd.h>
#import <fcntl.h>
#import <sys/stat.h>
#import <errno.h>

NSString *const LIBDiagnosticsDefaultsKey = @"LIGHTKIT_DIAGNOSTICS";

// the masks are the switch tags in settings, diagnostics-off is not a category
static const unsigned int diagnosticCategories[9] = {
    0x001, 0x002, 0x004, 0x008, 0x010, 0x020, 0x040, 0x080, 0x100,
};
static NSString *const diagnosticCategoryNames[9] = {
    @"scroll", @"font", @"text", @"tiles", @"memory", @"input", @"network", @"jit", @"performance",
};

static unsigned int cachedEnabledMask = (unsigned int)-1;
static BOOL mainRunLoopHeartbeatApplicationActive = YES;
static CFTimeInterval mainRunLoopHeartbeatExpectedFireTime;
static NSTimer *mainRunLoopHeartbeatTimer;
static const CFTimeInterval mainRunLoopHeartbeatInterval = 0.1;
static int persistentLogFileDescriptor = -1;
static NSUInteger persistentLogWritesSinceSync;
static NSMutableDictionary *boundedLogCounts;
static volatile int32_t logSequence;

static unsigned int maskFromEnvironment(void);
static void configurePersistentLog(unsigned int mask);
static void appendPersistentLogLine(NSString *line);
static NSString *sanitizedLogComponent(NSString *component);
static void logMessage(unsigned int mask, NSString *component, NSString *format, va_list arguments);

@implementation LIBDiagnostics

+ (void)mainRunLoopHeartbeatFired:(id)timer
{
    CFTimeInterval now;
    CFTimeInterval delay;

    if (timer != mainRunLoopHeartbeatTimer)
        return;
    if (!mainRunLoopHeartbeatApplicationActive)
        return;

    now = CACurrentMediaTime();
    delay = now - mainRunLoopHeartbeatExpectedFireTime;
    mainRunLoopHeartbeatExpectedFireTime = now + mainRunLoopHeartbeatInterval;
    if (delay >= mainRunLoopHeartbeatInterval) {
        LIBDiagnosticLogBoundedInternal(0x100, @"main-run-loop-stall", 0x200,
                                       @"delayMs=%.3f thresholdMs=%.3f webThreadIndependent=1",
                                       delay * 1000.0, mainRunLoopHeartbeatInterval * 1000.0);
    }
}

+ (void)diagnosticApplicationWillResignActive:(id)notification
{
    mainRunLoopHeartbeatApplicationActive = NO;
}

+ (void)diagnosticApplicationDidBecomeActive:(id)notification
{
    mainRunLoopHeartbeatApplicationActive = YES;
    mainRunLoopHeartbeatExpectedFireTime = CACurrentMediaTime() + mainRunLoopHeartbeatInterval;
}

+ (void)configureMainRunLoopHeartbeatForMask:(NSUInteger)mask{
    NSNotificationCenter *notificationCenter;

    [mainRunLoopHeartbeatTimer invalidate];
    mainRunLoopHeartbeatTimer = nil;

    notificationCenter = [NSNotificationCenter defaultCenter];
    [notificationCenter removeObserver:self name:UIApplicationWillResignActiveNotification object:nil];
    [notificationCenter removeObserver:self name:UIApplicationDidBecomeActiveNotification object:nil];

    if ((mask & 0x100) == 0)
        return;
    // a timer added from a background thread would never fire on the main run loop
    if (![NSThread isMainThread])
        return;

    mainRunLoopHeartbeatApplicationActive = YES;
    mainRunLoopHeartbeatExpectedFireTime = CACurrentMediaTime() + mainRunLoopHeartbeatInterval;
    mainRunLoopHeartbeatTimer = [NSTimer timerWithTimeInterval:mainRunLoopHeartbeatInterval
                                                       target:self
                                                     selector:@selector(mainRunLoopHeartbeatFired:)
                                                     userInfo:nil
                                                      repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:mainRunLoopHeartbeatTimer forMode:NSRunLoopCommonModes];
    [notificationCenter addObserver:self
                          selector:@selector(diagnosticApplicationWillResignActive:)
                              name:UIApplicationWillResignActiveNotification
                            object:nil];
    [notificationCenter addObserver:self
                          selector:@selector(diagnosticApplicationDidBecomeActive:)
                              name:UIApplicationDidBecomeActiveNotification
                            object:nil];
}

+ (void)configureEnvironmentFromDefaults
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    id value = [defaults objectForKey:LIBDiagnosticsDefaultsKey];
    unsigned int environmentMask;

    if (![value isKindOfClass:[NSString class]]) {
        value = [defaults objectForKey:@"WEBKIT_LIGHTWEIGHT_DIAGNOSTICS"];
        if (![value isKindOfClass:[NSString class]])
            value = [defaults objectForKey:@"WEBKIT_LEGACY_IOS_DIAGNOSTICS"];
        if ([value isKindOfClass:[NSString class]]) {
            [defaults setObject:value forKey:LIBDiagnosticsDefaultsKey];
            [defaults removeObjectForKey:@"WEBKIT_LIGHTWEIGHT_DIAGNOSTICS"];
            [defaults removeObjectForKey:@"WEBKIT_LEGACY_IOS_DIAGNOSTICS"];
        }
    }

    if ([value isKindOfClass:[NSString class]]) {
        unsigned int mask = [self maskFromCategoryString:value];
        if (mask == 0) {
            unsetenv("LIGHTKIT_DIAGNOSTICS");
            unsetenv("WEBKIT_LIGHTWEIGHT_DIAGNOSTICS");
        } else {
            NSString *categories = [self categoryStringFromMask:mask];
            setenv("LIGHTKIT_DIAGNOSTICS", [categories UTF8String], 1);
            setenv("WEBKIT_LIGHTWEIGHT_DIAGNOSTICS", [categories UTF8String], 1);
        }
    }

    environmentMask = maskFromEnvironment();
    configurePersistentLog(environmentMask);
    @synchronized(self) {
        cachedEnabledMask = environmentMask;
    }
    [self configureMainRunLoopHeartbeatForMask:environmentMask];
}

+ (void)flushPersistentLog
{
    @synchronized(self) {
        if (persistentLogFileDescriptor >= 0) {
            fsync(persistentLogFileDescriptor);
            persistentLogWritesSinceSync = 0;
        }
    }
}

+ (NSUInteger)enabledMask
{
    unsigned int mask;

    if ((int)cachedEnabledMask >= 0)
        return cachedEnabledMask;

    @synchronized(self) {
        if ((int)cachedEnabledMask < 0)
            cachedEnabledMask = maskFromEnvironment();
        mask = cachedEnabledMask;
    }
    return mask;
}

+ (BOOL)isCategoryEnabled:(NSUInteger)mask{
    if (mask == 0)
        return NO;
    return ([self enabledMask] & mask) == mask;
}

+ (NSUInteger)savedMaskForNextLaunch
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    id value = [defaults objectForKey:LIBDiagnosticsDefaultsKey];

    if ([value isKindOfClass:[NSString class]])
        return [self maskFromCategoryString:value];
    return [self enabledMask];
}

+ (void)setSavedMaskForNextLaunch:(NSUInteger)mask{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

    [defaults setObject:[self categoryStringFromMask:mask] forKey:LIBDiagnosticsDefaultsKey];
    [defaults synchronize];
}

+ (NSUInteger)maskFromCategoryString:(id)string{
    NSArray *components;
    NSCharacterSet *whitespace;
    unsigned int mask = 0;
    BOOL hasAll = NO;
    BOOL hasNone = NO;

    if ([string length] == 0)
        return 0;

    components = [string componentsSeparatedByString:@","];
    whitespace = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    for (NSString *component in components) {
        NSString *name = [[[component stringByTrimmingCharactersInSet:whitespace] lowercaseString] copy];
        NSUInteger index;

        if ([name length] == 0) {
            [name release];
            continue;
        }
        if ([name isEqualToString:@"none"]) {
            hasNone = YES;
        } else if ([name isEqualToString:@"all"]) {
            hasAll = YES;
        } else {
            for (index = 0; index < 9; index++) {
                if ([name isEqualToString:diagnosticCategoryNames[index]]) {
                    mask |= diagnosticCategories[index];
                    break;
                }
            }
        }
        [name release];
    }

    if (hasNone)
        return 0;
    if (hasAll)
        return 0x1ff;
    return mask;
}

+ (id)categoryStringFromMask:(NSUInteger)mask{
    NSMutableArray *names;
    NSUInteger index;

    mask &= 0x1ff;
    if (mask == 0)
        return @"none";
    if (mask == 0x1ff)
        return @"all";

    names = [NSMutableArray arrayWithCapacity:9];
    for (index = 0; index < 9; index++) {
        if ((mask & diagnosticCategories[index]) != 0)
            [names addObject:diagnosticCategoryNames[index]];
    }
    return [names componentsJoinedByString:@","];
}

+ (id)nameForCategory:(NSUInteger)mask{
    NSUInteger index;

    for (index = 0; index < 9; index++) {
        if (mask == diagnosticCategories[index])
            return diagnosticCategoryNames[index];
    }
    return @"unknown";
}

@end

static unsigned int maskFromEnvironment(void)
{
    const char *value = getenv("LIGHTKIT_DIAGNOSTICS");

    if (value == NULL)
        value = getenv("WEBKIT_LIGHTWEIGHT_DIAGNOSTICS");
    if (value == NULL)
        value = getenv("WEBKIT_LEGACY_IOS_DIAGNOSTICS");
    if (value == NULL)
        return 0;
    return [LIBDiagnostics maskFromCategoryString:[NSString stringWithUTF8String:value]];
}

static void configurePersistentLog(unsigned int mask)
{
    NSArray *searchPaths;
    NSString *documentsDirectory;
    NSString *logPath;

    @synchronized([LIBDiagnostics class]) {
        if (persistentLogFileDescriptor >= 0) {
            fsync(persistentLogFileDescriptor);
            close(persistentLogFileDescriptor);
            persistentLogFileDescriptor = -1;
        }
        persistentLogWritesSinceSync = 0;

        if (mask == 0) {
            unsetenv("LIGHTKIT_DIAGNOSTICS_FILE");
            unsetenv("WEBKIT_LIGHTWEIGHT_DIAGNOSTICS_FILE");
            return;
        }

        searchPaths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
        documentsDirectory = [searchPaths count] > 0 ? [searchPaths objectAtIndex:0] : nil;
        if ([documentsDirectory length] == 0) {
            unsetenv("LIGHTKIT_DIAGNOSTICS_FILE");
            unsetenv("WEBKIT_LIGHTWEIGHT_DIAGNOSTICS_FILE");
            return;
        }

        [[NSFileManager defaultManager] createDirectoryAtPath:documentsDirectory
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:NULL];
        logPath = [documentsDirectory stringByAppendingPathComponent:@"LightKitDiagnostics.log"];
        setenv("LIGHTKIT_DIAGNOSTICS_FILE", [logPath fileSystemRepresentation], 1);
        setenv("WEBKIT_LIGHTWEIGHT_DIAGNOSTICS_FILE", [logPath fileSystemRepresentation], 1);
        persistentLogFileDescriptor = open([logPath fileSystemRepresentation],
                                           O_WRONLY | O_APPEND | O_CREAT | O_TRUNC, 0600);
    }
}

static NSString *sanitizedLogComponent(NSString *component)
{
    if ([component length] == 0)
        return @"unspecified";
    return [[component stringByReplacingOccurrencesOfString:@"\n" withString:@" "]
            stringByReplacingOccurrencesOfString:@"\r" withString:@" "];
}

static void logMessage(unsigned int mask, NSString *component, NSString *format, va_list arguments)
{
    static const NSUInteger maximumMessageLength = 0x800;
    NSString *message;
    NSString *line;
    int sequence;
    unsigned int thread;

    if (![LIBDiagnostics isCategoryEnabled:mask])
        return;

    message = [[[NSString alloc] initWithFormat:format arguments:arguments] autorelease];
    message = sanitizedLogComponent(message);
    if ([message length] > maximumMessageLength) {
        message = [[message substringToIndex:maximumMessageLength] stringByAppendingString:@"...(truncated)"];
    }

    sequence = OSAtomicIncrement32Barrier(&logSequence);
    thread = (unsigned int)pthread_mach_thread_np(pthread_self());
    line = [NSString stringWithFormat:@"[LightKit][%@][sequence=%u][pid=%d][thread=%u] event=%@ %@",
            [LIBDiagnostics nameForCategory:mask],
            (unsigned int)sequence,
            (int)getpid(),
            thread,
            sanitizedLogComponent(component),
            message];
    NSLog(@"%@", line);
    appendPersistentLogLine(line);
}

static void appendPersistentLogLine(NSString *line)
{
    static const off_t maximumPersistentLogSize = 0x400000;
    NSData *data;
    NSUInteger length;
    ssize_t written;
    BOOL retry;

    if ([line length] == 0)
        return;
    data = [[line stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:YES];
    length = [data length];
    if (length == 0)
        return;

    @synchronized([LIBDiagnostics class]) {
        struct stat fileStatus;

        if (persistentLogFileDescriptor < 0)
            return;
        if (fstat(persistentLogFileDescriptor, &fileStatus) == 0 &&
            fileStatus.st_size >= maximumPersistentLogSize)
            return;

        do {
            written = write(persistentLogFileDescriptor, [data bytes], length);
            retry = (written < 0 && errno == EINTR);
        } while (retry);

        if (written == (ssize_t)length) {
            persistentLogWritesSinceSync++;
            if ((persistentLogWritesSinceSync & 0x1f) == 0)
                fsync(persistentLogFileDescriptor);
        }
    }
}

void LIBDiagnosticLogInternal(unsigned int mask, NSString *component, NSString *format, ...)
{
    va_list arguments;

    va_start(arguments, format);
    logMessage(mask, component, format, arguments);
    va_end(arguments);
}

void LIBDiagnosticLogBoundedInternal(unsigned int mask, NSString *component, unsigned int limit, NSString *format, ...)
{
    NSString *key;
    BOOL shouldLog = NO;

    if (limit == 0)
        return;
    if (![LIBDiagnostics isCategoryEnabled:mask])
        return;

    key = [NSString stringWithFormat:@"bounded:%@:%@",
           [LIBDiagnostics nameForCategory:mask], sanitizedLogComponent(component)];
    @synchronized([LIBDiagnostics class]) {
        NSUInteger count;

        if (boundedLogCounts == nil)
            boundedLogCounts = [[NSMutableDictionary alloc] init];
        count = [[boundedLogCounts objectForKey:key] unsignedIntegerValue];
        if (count < limit) {
            [boundedLogCounts setObject:[NSNumber numberWithUnsignedInteger:count + 1] forKey:key];
            shouldLog = YES;
        }
    }

    if (shouldLog) {
        va_list arguments;
        va_start(arguments, format);
        logMessage(mask, component, format, arguments);
        va_end(arguments);
    }
}

void LIBDiagnosticLogRateLimitedInternal(unsigned int mask, NSString *component, unsigned int interval, NSString *format, ...)
{
    NSString *key;
    BOOL shouldLog = NO;

    if (![LIBDiagnostics isCategoryEnabled:mask])
        return;

    key = [NSString stringWithFormat:@"rate:%@:%@",
           [LIBDiagnostics nameForCategory:mask], sanitizedLogComponent(component)];
    @synchronized([LIBDiagnostics class]) {
        NSUInteger count;

        if (boundedLogCounts == nil)
            boundedLogCounts = [[NSMutableDictionary alloc] init];
        count = [[boundedLogCounts objectForKey:key] unsignedIntegerValue];
        if (count == 0 || interval <= 1)
            shouldLog = YES;
        else
            shouldLog = ((count % interval) == 0);
        [boundedLogCounts setObject:[NSNumber numberWithUnsignedInteger:count + 1] forKey:key];
    }

    if (shouldLog) {
        va_list arguments;
        va_start(arguments, format);
        logMessage(mask, component, format, arguments);
        va_end(arguments);
    }
}

void LIBDiagnosticRecordMainScrollDuration(double startTime)
{
    static CFTimeInterval windowStartedAt;
    static unsigned long long totalMicroseconds;
    static unsigned long long maximumMicroseconds;
    static NSUInteger sampleCount;
    static NSUInteger over16Milliseconds;
    static NSUInteger over50Milliseconds;
    CFTimeInterval now;
    CFTimeInterval elapsedMicroseconds;
    unsigned long long microseconds;

    if (startTime == 0.0)
        return;
    if (![LIBDiagnostics isCategoryEnabled:0x100])
        return;

    now = CACurrentMediaTime();
    elapsedMicroseconds = (now - startTime) * 1000000.0;
    if (elapsedMicroseconds < 0.0)
        elapsedMicroseconds = 0.0;
    microseconds = (unsigned long long)elapsedMicroseconds;

    if (windowStartedAt == 0.0)
        windowStartedAt = startTime;
    sampleCount++;
    totalMicroseconds += microseconds;
    if (microseconds > maximumMicroseconds)
        maximumMicroseconds = microseconds;
    if (microseconds >= 16000)
        over16Milliseconds++;
    if (microseconds >= 50000)
        over50Milliseconds++;

    if (now - windowStartedAt >= 5.0) {
        LIBDiagnosticLogInternal(0x100, @"frontend-aggregate",
                                 @"windowMs=%.0f format=count/totalUs/maxUs/over16ms/over50ms scrollMain=%lu/%llu/%llu/%lu/%lu",
                                 (now - windowStartedAt) * 1000.0,
                                 sampleCount, totalMicroseconds, maximumMicroseconds,
                                 over16Milliseconds, over50Milliseconds);
        windowStartedAt = now;
        totalMicroseconds = 0;
        maximumMicroseconds = 0;
        sampleCount = 0;
        over16Milliseconds = 0;
        over50Milliseconds = 0;
    }
}
