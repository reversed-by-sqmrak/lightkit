// AVAssetResourceLoaderDelegate, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_PROTO_AVASSETRESOURCELOADERDELEGATE_H
#define LEGACY_IOS_PROTO_AVASSETRESOURCELOADERDELEGATE_H

#import "LegacyIOSWebKitTypes.h"

@protocol AVAssetResourceLoaderDelegate <NSObject>
@optional
- (BOOL)resourceLoader:(id)arg1 shouldWaitForLoadingOfRequestedResource:(id)arg2;
- (void)resourceLoader:(id)arg1 didCancelLoadingRequest:(id)arg2;
@end

#endif
