// LegacyIOSDOMHTMLMediaElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLMEDIAELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLMEDIAELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLMediaElement : LegacyIOSDOMHTMLElement

@property (readonly, assign) LegacyIOSDOMMediaError * error;
@property (copy) NSString * src;
@property (readonly, copy) NSString * currentSrc;
@property (copy) NSString * crossOrigin;
@property (readonly, assign) unsigned short networkState;
@property (copy) NSString * preload;
@property (readonly, assign) LegacyIOSDOMTimeRanges * buffered;
@property (readonly, assign) unsigned short readyState;
@property (readonly, assign) BOOL seeking;
@property (assign) double currentTime;
@property (readonly, assign) double duration;
@property (readonly, assign) BOOL paused;
@property (assign) double defaultPlaybackRate;
@property (assign) double playbackRate;
@property (readonly, assign) LegacyIOSDOMTimeRanges * played;
@property (readonly, assign) LegacyIOSDOMTimeRanges * seekable;
@property (readonly, assign) BOOL ended;
@property (assign) BOOL autoplay;
@property (assign) BOOL loop;
@property (assign) BOOL controls;
@property (assign) double volume;
@property (assign) BOOL muted;
@property (assign) BOOL defaultMuted;
@property (assign) BOOL webkitPreservesPitch;
@property (readonly, assign) BOOL webkitHasClosedCaptions;
@property (assign) BOOL webkitClosedCaptionsVisible;
@property (copy) NSString * mediaGroup;

- (void)load;
- (id)canPlayType:(id)arg1;
- (double)getStartDate;
- (void)play;
- (void)pause;
- (void)fastSeek:(double)arg1;
@end

#endif
