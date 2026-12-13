// LegacyIOS_WebCoreLocationUpdateThreadingProxy, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOS_WEBCORELOCATIONUPDATETHREADINGPROXY_H
#define LEGACY_IOS_LEGACYIOS_WEBCORELOCATIONUPDATETHREADINGPROXY_H

#import "LegacyIOSWebKitTypes.h"
#import "WebGeolocationCoreLocationUpdateListener.h"

@interface LegacyIOS_WebCoreLocationUpdateThreadingProxy : NSObject <WebGeolocationCoreLocationUpdateListener>

- (id)initWithProvider:(id)arg1;
- (void)geolocationAuthorizationGranted;
- (void)geolocationAuthorizationDenied;
- (void)positionChanged:(void *)arg1;
- (void)errorOccurred:(id)arg1;
- (void)resetGeolocation;
@end

#endif
