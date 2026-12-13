// LegacyIOSDOMHTMLVideoElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLVIDEOELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLVIDEOELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLMediaElement.h"

@interface LegacyIOSDOMHTMLVideoElement : LegacyIOSDOMHTMLMediaElement

@property (assign) unsigned int width;
@property (assign) unsigned int height;
@property (readonly, assign) unsigned int videoWidth;
@property (readonly, assign) unsigned int videoHeight;
@property (copy) NSString * poster;
@property (assign) BOOL playsInline;
@property (readonly, assign) BOOL webkitSupportsFullscreen;
@property (readonly, assign) BOOL webkitDisplayingFullscreen;

- (void)webkitEnterFullscreen;
- (void)webkitExitFullscreen;
- (void)webkitEnterFullScreen;
- (void)webkitExitFullScreen;
@end

#endif
