// LegacyIOSWebDefaultPolicyDelegate, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBDEFAULTPOLICYDELEGATE_H
#define LEGACY_IOS_LEGACYIOSWEBDEFAULTPOLICYDELEGATE_H

#import "LegacyIOSWebKitTypes.h"
#import "WebPolicyDelegate.h"

@interface LegacyIOSWebDefaultPolicyDelegate : NSObject <WebPolicyDelegate>

- (void)webView:(id)arg1 unableToImplementPolicyWithError:(id)arg2 frame:(id)arg3;
- (void)webView:(id)arg1 decidePolicyForMIMEType:(id)arg2 request:(id)arg3 frame:(id)arg4 decisionListener:(id)arg5;
- (void)webView:(id)arg1 decidePolicyForNavigationAction:(id)arg2 request:(id)arg3 frame:(id)arg4 decisionListener:(id)arg5;
- (void)webView:(id)arg1 decidePolicyForNewWindowAction:(id)arg2 request:(id)arg3 newFrameName:(id)arg4 decisionListener:(id)arg5;
- (BOOL)webView:(id)arg1 shouldGoToHistoryItem:(id)arg2;

+ (id)sharedPolicyDelegate;
@end

#endif
