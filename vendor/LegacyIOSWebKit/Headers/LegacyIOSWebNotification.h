// LegacyIOSWebNotification, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBNOTIFICATION_H
#define LEGACY_IOS_LEGACYIOSWEBNOTIFICATION_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebNotification : NSObject

- (id)init;
- (void)dealloc;
- (id)title;
- (id)body;
- (id)tag;
- (id)iconURL;
- (id)lang;
- (id)dir;
- (id)origin;
- (id)notificationID;
- (void)dispatchShowEvent;
- (void)dispatchCloseEvent;
- (void)dispatchClickEvent;
- (void)dispatchErrorEvent;
- (void)finalize;
@end

#endif
