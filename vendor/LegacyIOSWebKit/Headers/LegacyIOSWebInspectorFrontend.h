// LegacyIOSWebInspectorFrontend, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBINSPECTORFRONTEND_H
#define LEGACY_IOS_LEGACYIOSWEBINSPECTORFRONTEND_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebInspectorFrontend : NSObject

- (void)attach;
- (void)detach;
- (void)close;
- (BOOL)isDebuggingEnabled;
- (void)setDebuggingEnabled:(BOOL)arg1;
- (BOOL)isProfilingJavaScript;
- (void)startProfilingJavaScript;
- (void)stopProfilingJavaScript;
- (BOOL)isTimelineProfilingEnabled;
- (void)setTimelineProfilingEnabled:(BOOL)arg1;
- (void)showConsole;
@end

#endif
