// LegacyIOSDOMWheelEvent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMWHEELEVENT_H
#define LEGACY_IOS_LEGACYIOSDOMWHEELEVENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMMouseEvent.h"

@interface LegacyIOSDOMWheelEvent : LegacyIOSDOMMouseEvent

@property (readonly, assign) int wheelDeltaX;
@property (readonly, assign) int wheelDeltaY;
@property (readonly, assign) int wheelDelta;
@property (readonly, assign) BOOL isHorizontal;

- (double)deltaX;
- (double)deltaY;
- (double)deltaZ;
- (unsigned int)deltaMode;
- (BOOL)webkitDirectionInvertedFromDevice;
- (void)initWheelEvent:(int)arg1 wheelDeltaY:(int)arg2 view:(id)arg3 screenX:(int)arg4 screenY:(int)arg5 clientX:(int)arg6 clientY:(int)arg7 ctrlKey:(BOOL)arg8 altKey:(BOOL)arg9 shiftKey:(BOOL)arg10 metaKey:(BOOL)arg11;
@end

#endif
