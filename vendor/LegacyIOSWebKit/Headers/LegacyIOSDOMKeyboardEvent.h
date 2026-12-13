// LegacyIOSDOMKeyboardEvent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMKEYBOARDEVENT_H
#define LEGACY_IOS_LEGACYIOSDOMKEYBOARDEVENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMUIEvent.h"

@interface LegacyIOSDOMKeyboardEvent : LegacyIOSDOMUIEvent

@property (readonly, copy) NSString * keyIdentifier;
@property (readonly, assign) unsigned int location;
@property (readonly, assign) unsigned int keyLocation;
@property (readonly, assign) BOOL ctrlKey;
@property (readonly, assign) BOOL shiftKey;
@property (readonly, assign) BOOL altKey;
@property (readonly, assign) BOOL metaKey;
@property (readonly, assign) BOOL altGraphKey;
@property (readonly, assign) int keyCode;
@property (readonly, assign) int charCode;

- (BOOL)getModifierState:(id)arg1;
- (void)initKeyboardEvent:(id)arg1 canBubble:(BOOL)arg2 cancelable:(BOOL)arg3 view:(id)arg4 keyIdentifier:(id)arg5 location:(unsigned int)arg6 ctrlKey:(BOOL)arg7 altKey:(BOOL)arg8 shiftKey:(BOOL)arg9 metaKey:(BOOL)arg10 altGraphKey:(BOOL)arg11;
- (void)initKeyboardEvent:(id)arg1 canBubble:(BOOL)arg2 cancelable:(BOOL)arg3 view:(id)arg4 keyIdentifier:(id)arg5 location:(unsigned int)arg6 ctrlKey:(BOOL)arg7 altKey:(BOOL)arg8 shiftKey:(BOOL)arg9 metaKey:(BOOL)arg10;
- (void)initKeyboardEvent:(id)arg1 canBubble:(BOOL)arg2 cancelable:(BOOL)arg3 view:(id)arg4 keyIdentifier:(id)arg5 keyLocation:(unsigned int)arg6 ctrlKey:(BOOL)arg7 altKey:(BOOL)arg8 shiftKey:(BOOL)arg9 metaKey:(BOOL)arg10 altGraphKey:(BOOL)arg11;
- (void)initKeyboardEvent:(id)arg1 canBubble:(BOOL)arg2 cancelable:(BOOL)arg3 view:(id)arg4 keyIdentifier:(id)arg5 keyLocation:(unsigned int)arg6 ctrlKey:(BOOL)arg7 altKey:(BOOL)arg8 shiftKey:(BOOL)arg9 metaKey:(BOOL)arg10;
@end

#endif
