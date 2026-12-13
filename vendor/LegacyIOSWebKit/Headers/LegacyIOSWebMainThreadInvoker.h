// LegacyIOSWebMainThreadInvoker, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBMAINTHREADINVOKER_H
#define LEGACY_IOS_LEGACYIOSWEBMAINTHREADINVOKER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebMainThreadInvoker : NSProxy

- (id)initWithTarget:(id)arg1;
- (void)forwardInvocation:(id)arg1;
- (id)methodSignatureForSelector:(SEL)arg1;
- (void)handleException:(id)arg1;
@end

#endif
