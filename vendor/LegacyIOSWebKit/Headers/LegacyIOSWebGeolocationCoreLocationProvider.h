// LegacyIOSWebGeolocationCoreLocationProvider, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBGEOLOCATIONCORELOCATIONPROVIDER_H
#define LEGACY_IOS_LEGACYIOSWEBGEOLOCATIONCORELOCATIONPROVIDER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebGeolocationCoreLocationProvider : NSObject <CLLocationManagerDelegate>

- (void)createLocationManager;
- (id)initWithListener:(id)arg1;
- (void)dealloc;
- (void)requestGeolocationAuthorization;
- (void)start;
- (void)stop;
- (void)locationManager:(id)arg1 didChangeAuthorizationStatus:(int)arg2;
- (void)sendLocation:(id)arg1;
- (void)locationManager:(id)arg1 didUpdateToLocation:(id)arg2 fromLocation:(id)arg3;
- (void)locationManager:(id)arg1 didFailWithError:(id)arg2;
- (void)setEnableHighAccuracy:(BOOL)arg1;
@end

#endif
