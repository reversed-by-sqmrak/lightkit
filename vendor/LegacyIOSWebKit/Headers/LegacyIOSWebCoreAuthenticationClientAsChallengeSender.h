// LegacyIOSWebCoreAuthenticationClientAsChallengeSender, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBCOREAUTHENTICATIONCLIENTASCHALLENGESENDER_H
#define LEGACY_IOS_LEGACYIOSWEBCOREAUTHENTICATIONCLIENTASCHALLENGESENDER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebCoreAuthenticationClientAsChallengeSender : NSObject <NSURLAuthenticationChallengeSender>

- (id)initWithAuthenticationClient:(void *)arg1;
- (void *)client;
- (void)detachClient;
- (void)performDefaultHandlingForAuthenticationChallenge:(id)arg1;
- (void)rejectProtectionSpaceAndContinueWithChallenge:(id)arg1;
- (void)useCredential:(id)arg1 forAuthenticationChallenge:(id)arg2;
- (void)continueWithoutCredentialForAuthenticationChallenge:(id)arg1;
- (void)cancelAuthenticationChallenge:(id)arg1;
@end

#endif
