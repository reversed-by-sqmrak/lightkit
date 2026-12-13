// WebLegacyIOSAVAssetResourceLoaderDelegate, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBLEGACYIOSAVASSETRESOURCELOADERDELEGATE_H
#define LEGACY_IOS_WEBLEGACYIOSAVASSETRESOURCELOADERDELEGATE_H

#import "LegacyIOSWebKitTypes.h"
#import "AVAssetResourceLoaderDelegate.h"

@interface WebLegacyIOSAVAssetResourceLoaderDelegate : NSObject <AVAssetResourceLoaderDelegate>

- (id)init;
- (BOOL)resourceLoader:(id)arg1 shouldWaitForLoadingOfRequestedResource:(id)arg2;
- (void)resourceLoader:(id)arg1 didCancelLoadingRequest:(id)arg2;
- (void)loaderDidFinish:(id)arg1 forRequest:(id)arg2;
- (void)invalidate;
- (void)dealloc;
@end

#endif
