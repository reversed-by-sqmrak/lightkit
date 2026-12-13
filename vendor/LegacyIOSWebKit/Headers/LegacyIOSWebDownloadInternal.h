// LegacyIOSWebDownloadInternal, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBDOWNLOADINTERNAL_H
#define LEGACY_IOS_LEGACYIOSWEBDOWNLOADINTERNAL_H

#import "LegacyIOSWebKitTypes.h"
#import "NSURLDownloadDelegate.h"

@interface LegacyIOSWebDownloadInternal : NSObject <NSURLDownloadDelegate>

- (void)dealloc;
- (void)setRealDelegate:(id)arg1;
- (BOOL)respondsToSelector:(SEL)arg1;
- (void)downloadDidBegin:(id)arg1;
- (id)download:(id)arg1 willSendRequest:(id)arg2 redirectResponse:(id)arg3;
- (void)download:(id)arg1 didReceiveAuthenticationChallenge:(id)arg2;
- (void)download:(id)arg1 didReceiveResponse:(id)arg2;
- (void)download:(id)arg1 didReceiveDataOfLength:(unsigned int)arg2;
- (BOOL)download:(id)arg1 shouldDecodeSourceDataOfMIMEType:(id)arg2;
- (void)download:(id)arg1 decideDestinationWithSuggestedFilename:(id)arg2;
- (void)download:(id)arg1 didCreateDestination:(id)arg2;
- (void)downloadDidFinish:(id)arg1;
- (void)download:(id)arg1 didFailWithError:(id)arg2;
@end

#endif
