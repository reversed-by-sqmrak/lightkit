// LegacyIOSWebFramePolicyListener, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBFRAMEPOLICYLISTENER_H
#define LEGACY_IOS_LEGACYIOSWEBFRAMEPOLICYLISTENER_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWebPolicyDecisionListener.h"
#import "LegacyIOSWebFormSubmissionListener.h"

@interface LegacyIOSWebFramePolicyListener : NSObject <LegacyIOSWebPolicyDecisionListener, LegacyIOSWebFormSubmissionListener>

- (void)invalidate;
- (void)dealloc;
- (void)receivedPolicyDecision:(unsigned char)arg1;
- (void)ignore;
- (void)download;
- (void)use;
- (void)continue;

+ (void)initialize;
@end

#endif
