// LegacyIOSDOMUIEvent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMUIEVENT_H
#define LEGACY_IOS_LEGACYIOSDOMUIEVENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMEvent.h"

@interface LegacyIOSDOMUIEvent : LegacyIOSDOMEvent

@property (readonly, assign) LegacyIOSDOMAbstractView * view;
@property (readonly, assign) int detail;
@property (readonly, assign) int keyCode;
@property (readonly, assign) int charCode;
@property (readonly, assign) int layerX;
@property (readonly, assign) int layerY;
@property (readonly, assign) int pageX;
@property (readonly, assign) int pageY;
@property (readonly, assign) int which;

- (void)initUIEvent:(id)arg1 :(BOOL)arg2 :(BOOL)arg3 :(id)arg4 :(int)arg5;
- (void)initUIEvent:(id)arg1 canBubble:(BOOL)arg2 cancelable:(BOOL)arg3 view:(id)arg4 detail:(int)arg5;
@end

#endif
