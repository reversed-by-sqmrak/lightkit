// WebLegacyIOSResourceLoaderConnection, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBLEGACYIOSRESOURCELOADERCONNECTION_H
#define LEGACY_IOS_WEBLEGACYIOSRESOURCELOADERCONNECTION_H

#import "LegacyIOSWebKitTypes.h"

@interface WebLegacyIOSResourceLoaderConnection : NSObject

- (id)initWithLoadingRequest:(id)arg1 owner:(id)arg2;
- (void)finishWithError:(id)arg1;
- (void)start;
- (void)cancel;
- (void)abortForInvalidation;
- (void)connection:(id)arg1 didReceiveResponse:(id)arg2;
- (void)connection:(id)arg1 didReceiveData:(id)arg2;
- (void)connectionDidFinishLoading:(id)arg1;
- (void)connection:(id)arg1 didFailWithError:(id)arg2;
- (void)dealloc;
@end

#endif
