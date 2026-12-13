// LegacyIOSDOMMouseEvent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMMOUSEEVENT_H
#define LEGACY_IOS_LEGACYIOSDOMMOUSEEVENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMUIEvent.h"

@interface LegacyIOSDOMMouseEvent : LegacyIOSDOMUIEvent

@property (readonly, assign) int screenX;
@property (readonly, assign) int screenY;
@property (readonly, assign) int clientX;
@property (readonly, assign) int clientY;
@property (readonly, assign) BOOL ctrlKey;
@property (readonly, assign) BOOL shiftKey;
@property (readonly, assign) BOOL altKey;
@property (readonly, assign) BOOL metaKey;
@property (readonly, assign) short button;
@property (readonly, assign) id<LegacyIOSDOMEventTarget> relatedTarget;
@property (readonly, assign) int offsetX;
@property (readonly, assign) int offsetY;
@property (readonly, assign) int x;
@property (readonly, assign) int y;
@property (readonly, assign) LegacyIOSDOMNode * fromElement;
@property (readonly, assign) LegacyIOSDOMNode * toElement;

- (void)initMouseEvent:(id)arg1 :(BOOL)arg2 :(BOOL)arg3 :(id)arg4 :(int)arg5 :(int)arg6 :(int)arg7 :(int)arg8 :(int)arg9 :(BOOL)arg10 :(BOOL)arg11 :(BOOL)arg12 :(BOOL)arg13 :(unsigned short)arg14 :(id)arg15;
- (void)initMouseEvent:(id)arg1 canBubble:(BOOL)arg2 cancelable:(BOOL)arg3 view:(id)arg4 detail:(int)arg5 screenX:(int)arg6 screenY:(int)arg7 clientX:(int)arg8 clientY:(int)arg9 ctrlKey:(BOOL)arg10 altKey:(BOOL)arg11 shiftKey:(BOOL)arg12 metaKey:(BOOL)arg13 button:(unsigned short)arg14 relatedTarget:(id)arg15;
@end

#endif
