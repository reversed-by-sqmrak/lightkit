// WebDownloadDelegate, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_PROTO_WEBDOWNLOADDELEGATE_H
#define LEGACY_IOS_PROTO_WEBDOWNLOADDELEGATE_H

#import "LegacyIOSWebKitTypes.h"
#import "NSURLDownloadDelegate.h"

@protocol WebDownloadDelegate <NSObject, NSURLDownloadDelegate>
@optional
- (void)downloadDidBegin:(id)arg1;
- (id)download:(id)arg1 willSendRequest:(id)arg2 redirectResponse:(id)arg3;
- (BOOL)download:(id)arg1 canAuthenticateAgainstProtectionSpace:(id)arg2;
- (void)download:(id)arg1 didReceiveAuthenticationChallenge:(id)arg2;
- (BOOL)downloadShouldUseCredentialStorage:(id)arg1;
- (void)download:(id)arg1 didReceiveResponse:(id)arg2;
- (void)download:(id)arg1 willResumeWithResponse:(id)arg2 fromByte:(long long)arg3;
- (void)download:(id)arg1 didReceiveDataOfLength:(unsigned int)arg2;
- (BOOL)download:(id)arg1 shouldDecodeSourceDataOfMIMEType:(id)arg2;
- (void)download:(id)arg1 decideDestinationWithSuggestedFilename:(id)arg2;
- (void)download:(id)arg1 didCreateDestination:(id)arg2;
- (void)downloadDidFinish:(id)arg1;
- (void)download:(id)arg1 didFailWithError:(id)arg2;
@end

#endif
