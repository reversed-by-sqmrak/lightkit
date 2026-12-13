// LegacyIOS_WebSafeForwarder, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOS_WEBSAFEFORWARDER_H
#define LEGACY_IOS_LEGACYIOS_WEBSAFEFORWARDER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOS_WebSafeForwarder : NSObject

@property (nonatomic, readonly, assign) id asyncForwarder;

- (id)initWithTarget:(id)arg1 defaultTarget:(id)arg2;
- (void)dealloc;
- (void)clearTarget;
- (void)forwardInvocation:(id)arg1;
- (BOOL)respondsToSelector:(SEL)arg1;
- (id)methodSignatureForSelector:(SEL)arg1;
@end

#endif
