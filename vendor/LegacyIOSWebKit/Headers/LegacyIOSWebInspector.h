// LegacyIOSWebInspector, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBINSPECTOR_H
#define LEGACY_IOS_LEGACYIOSWEBINSPECTOR_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebInspector : NSObject

@property (nonatomic, readonly, assign, getter=isOpen) BOOL open;

- (id)initWithInspectedWebView:(id)arg1;
- (void)dealloc;
- (void)inspectedWebViewClosed;
- (void)showWindow;
- (void)show:(id)arg1;
- (void)showConsole:(id)arg1;
- (BOOL)isDebuggingJavaScript;
- (void)toggleDebuggingJavaScript:(id)arg1;
- (void)startDebuggingJavaScript:(id)arg1;
- (void)stopDebuggingJavaScript:(id)arg1;
- (BOOL)isProfilingJavaScript;
- (void)toggleProfilingJavaScript:(id)arg1;
- (void)startProfilingJavaScript:(id)arg1;
- (void)stopProfilingJavaScript:(id)arg1;
- (BOOL)isJavaScriptProfilingEnabled;
- (void)setJavaScriptProfilingEnabled:(BOOL)arg1;
- (BOOL)isTimelineProfilingEnabled;
- (void)setTimelineProfilingEnabled:(BOOL)arg1;
- (void)close:(id)arg1;
- (void)attach:(id)arg1;
- (void)detach:(id)arg1;
- (void)evaluateInFrontend:(id)arg1 script:(id)arg2;
- (void)setFrontend:(id)arg1;
- (void)releaseFrontend;
@end

#endif
