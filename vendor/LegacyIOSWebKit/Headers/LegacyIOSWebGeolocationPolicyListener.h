// LegacyIOSWebGeolocationPolicyListener, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBGEOLOCATIONPOLICYLISTENER_H
#define LEGACY_IOS_LEGACYIOSWEBGEOLOCATIONPOLICYLISTENER_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWebAllowDenyPolicyListener.h"

@interface LegacyIOSWebGeolocationPolicyListener : NSObject <LegacyIOSWebAllowDenyPolicyListener>

- (void)allow;
- (void)deny;
- (void)denyOnlyThisRequest;
- (BOOL)shouldClearCache;
@end

#endif
