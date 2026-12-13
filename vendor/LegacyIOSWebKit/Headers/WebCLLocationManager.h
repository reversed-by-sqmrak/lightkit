// WebCLLocationManager, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBCLLOCATIONMANAGER_H
#define LEGACY_IOS_WEBCLLOCATIONMANAGER_H

#import "LegacyIOSWebKitTypes.h"

@interface WebCLLocationManager : NSObject <CLLocationManagerDelegate>

- (id)initWithWebsiteIdentifier:(void *)arg1 client:(struct Client *)arg2 mode:(BOOL)arg3;
- (void)dealloc;
- (void)stop;
- (void)setEnableHighAccuracy:(BOOL)arg1;
- (void)handleLegacyAuthorizationStatus:(int)arg1;
- (void)beginAuthorization;
- (void)locationManager:(id)arg1 didChangeAuthorizationStatus:(int)arg2;
- (void)locationManager:(id)arg1 didUpdateToLocation:(id)arg2 fromLocation:(id)arg3;
- (void)locationManager:(id)arg1 didFailWithError:(id)arg2;
@end

#endif
