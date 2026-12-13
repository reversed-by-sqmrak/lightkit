// LegacyIOSWebPolicyDecisionListener, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBPOLICYDECISIONLISTENER_H
#define LEGACY_IOS_LEGACYIOSWEBPOLICYDECISIONLISTENER_H

#import "LegacyIOSWebKitTypes.h"

@protocol LegacyIOSWebPolicyDecisionListener <NSObject>
@end

@interface LegacyIOSWebPolicyDecisionListener : NSObject <LegacyIOSWebPolicyDecisionListener>

- (id)_initWithTarget:(id)arg1 action:(SEL)arg2;
- (void)dealloc;
- (void)_usePolicy:(unsigned char)arg1;
- (void)_invalidate;
- (void)use;
- (void)ignore;
- (void)download;
@end

#endif
