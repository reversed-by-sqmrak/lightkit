// LegacyIOSWebDeviceOrientationProviderMock, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBDEVICEORIENTATIONPROVIDERMOCK_H
#define LEGACY_IOS_LEGACYIOSWEBDEVICEORIENTATIONPROVIDERMOCK_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWebDeviceOrientationProvider.h"
#import "LegacyIOSWebDeviceOrientationProvider.h"

@protocol LegacyIOSWebDeviceOrientationProviderMock <NSObject>
@optional
- (void)startUpdating;
- (void)stopUpdating;
- (id)lastOrientation;
@end

@interface LegacyIOSWebDeviceOrientationProviderMock : NSObject <LegacyIOSWebDeviceOrientationProviderMock, LegacyIOSWebDeviceOrientationProvider, LegacyIOSWebDeviceOrientationProvider>

- (id)init;
- (void)dealloc;
- (void)setOrientation:(id)arg1;
- (void)startUpdating;
- (void)stopUpdating;
- (id)lastOrientation;
- (void)setController:(struct DeviceOrientationController *)arg1;

+ (id)shared;
@end

#endif
