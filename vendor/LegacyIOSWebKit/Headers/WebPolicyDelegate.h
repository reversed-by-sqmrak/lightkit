// WebPolicyDelegate, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_PROTO_WEBPOLICYDELEGATE_H
#define LEGACY_IOS_PROTO_WEBPOLICYDELEGATE_H

#import "LegacyIOSWebKitTypes.h"

@protocol WebPolicyDelegate <NSObject>
@optional
- (void)webView:(id)arg1 decidePolicyForNavigationAction:(id)arg2 request:(id)arg3 frame:(id)arg4 decisionListener:(id)arg5;
- (void)webView:(id)arg1 decidePolicyForNewWindowAction:(id)arg2 request:(id)arg3 newFrameName:(id)arg4 decisionListener:(id)arg5;
- (void)webView:(id)arg1 decidePolicyForMIMEType:(id)arg2 request:(id)arg3 frame:(id)arg4 decisionListener:(id)arg5;
- (void)webView:(id)arg1 unableToImplementPolicyWithError:(id)arg2 frame:(id)arg3;
@end

#endif
