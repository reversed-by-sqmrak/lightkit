// LegacyIOSWebGeolocationProviderIOS, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBGEOLOCATIONPROVIDERIOS_H
#define LEGACY_IOS_LEGACYIOSWEBGEOLOCATIONPROVIDERIOS_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWebGeolocationProvider.h"

@interface LegacyIOSWebGeolocationProviderIOS : NSObject <LegacyIOSWebGeolocationProvider>

- (void)dealloc;
- (void)suspend;
- (void)resume;
- (void)_handlePendingInitialPosition:(id)arg1;
- (void)registerWebView:(id)arg1;
- (void)unregisterWebView:(id)arg1;
- (id)lastPosition;
- (void)setEnableHighAccuracy:(BOOL)arg1;
- (void)initializeGeolocationForWebView:(id)arg1 listener:(id)arg2;
- (void)geolocationAuthorizationGranted;
- (void)geolocationAuthorizationDenied;
- (void)stopTrackingWebView:(id)arg1;
- (void)positionChanged:(id)arg1;
- (void)errorOccurred:(id)arg1;
- (void)resetGeolocation;

+ (id)sharedGeolocationProvider;
@end

#endif
