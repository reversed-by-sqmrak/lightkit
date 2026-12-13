// WebKitFullScreenListener, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBKITFULLSCREENLISTENER_H
#define LEGACY_IOS_WEBKITFULLSCREENLISTENER_H

#import "LegacyIOSWebKitTypes.h"

@protocol WebKitFullScreenListener <NSObject>
@end

@interface WebKitFullScreenListener : NSObject <WebKitFullScreenListener>

- (id)initWithElement:(void *)arg1 initialCompletionHandler:(void *)arg2 finalCompletionHandler:(void *)arg3;
- (void)webkitWillEnterFullScreen;
- (void)webkitDidEnterFullScreen;
- (void)webkitWillExitFullScreen;
- (void)webkitDidExitFullScreen;
@end

#endif
