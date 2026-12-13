// LegacyIOS_WebSafeAsyncForwarder, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOS_WEBSAFEASYNCFORWARDER_H
#define LEGACY_IOS_LEGACYIOS_WEBSAFEASYNCFORWARDER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOS_WebSafeAsyncForwarder : NSObject

- (id)initWithForwarder:(id)arg1;
- (void)clearForwarder;
- (void)forwardInvocation:(id)arg1;
- (BOOL)respondsToSelector:(SEL)arg1;
- (id)methodSignatureForSelector:(SEL)arg1;
@end

#endif
