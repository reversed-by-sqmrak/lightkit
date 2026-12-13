// WebLegacyIOSMediaObserver, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBLEGACYIOSMEDIAOBSERVER_H
#define LEGACY_IOS_WEBLEGACYIOSMEDIAOBSERVER_H

#import "LegacyIOSWebKitTypes.h"

@interface WebLegacyIOSMediaObserver : NSObject

- (id)initWithOwner:(void *)arg1;
- (void)startObservingItem:(id)arg1 player:(id)arg2 layer:(id)arg3;
- (void)invalidate;
- (void)disconnectOwner;
- (void)handleKeyPathOnWebThread:(id)arg1;
- (void)observeValueForKeyPath:(id)arg1 ofObject:(id)arg2 change:(id)arg3 context:(void *)arg4;
- (void)itemDidPlayToEndOnWebThread:(id)arg1;
- (void)itemDidPlayToEnd:(id)arg1;
- (void)itemFailedToPlayToEndOnWebThread:(id)arg1;
- (void)itemFailedToPlayToEnd:(id)arg1;
- (void)dealloc;
@end

#endif
