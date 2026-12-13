// LIBDiagnostics.
#import "LWKCommon.h"

@interface LIBDiagnostics : NSObject
+ (void)mainRunLoopHeartbeatFired:(id)arg1;
+ (void)diagnosticApplicationWillResignActive:(id)arg1;
+ (void)diagnosticApplicationDidBecomeActive:(id)arg1;
+ (void)configureMainRunLoopHeartbeatForMask:(NSUInteger)arg1;
+ (void)configureEnvironmentFromDefaults;
+ (void)flushPersistentLog;
+ (NSUInteger)enabledMask;
+ (BOOL)isCategoryEnabled:(NSUInteger)arg1;
+ (NSUInteger)savedMaskForNextLaunch;
+ (void)setSavedMaskForNextLaunch:(NSUInteger)arg1;
+ (NSUInteger)maskFromCategoryString:(id)arg1;
+ (id)categoryStringFromMask:(NSUInteger)arg1;
+ (id)nameForCategory:(NSUInteger)arg1;
@end

// logging entry points used across the app; mask selects diagnostic categories, component
// names the subsystem and format is the message
void LIBDiagnosticLogInternal(unsigned int mask, NSString *component, NSString *format, ...);
void LIBDiagnosticLogBoundedInternal(unsigned int mask, NSString *component, unsigned int limit, NSString *format, ...);
void LIBDiagnosticLogRateLimitedInternal(unsigned int mask, NSString *component, unsigned int interval, NSString *format, ...);
void LIBDiagnosticRecordMainScrollDuration(double seconds);
extern NSString *const LIBDiagnosticsDefaultsKey;
