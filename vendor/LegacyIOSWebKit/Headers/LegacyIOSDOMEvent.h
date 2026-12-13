// LegacyIOSDOMEvent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMEVENT_H
#define LEGACY_IOS_LEGACYIOSDOMEVENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMEvent : LegacyIOSDOMObject

@property (readonly, copy) NSString * type;
@property (readonly, assign) id<LegacyIOSDOMEventTarget> target;
@property (readonly, assign) id<LegacyIOSDOMEventTarget> currentTarget;
@property (readonly, assign) unsigned short eventPhase;
@property (readonly, assign) BOOL bubbles;
@property (readonly, assign) BOOL cancelable;
@property (readonly, assign) unsigned long long timeStamp;
@property (readonly, assign) id<LegacyIOSDOMEventTarget> srcElement;
@property (assign) BOOL returnValue;
@property (assign) BOOL cancelBubble;

- (void)initEvent:(id)arg1 :(BOOL)arg2 :(BOOL)arg3;
- (void)dealloc;
- (BOOL)composed;
- (BOOL)defaultPrevented;
- (BOOL)isTrusted;
- (void)stopPropagation;
- (void)preventDefault;
- (void)initEvent:(id)arg1 canBubbleArg:(BOOL)arg2 cancelableArg:(BOOL)arg3;
- (void)stopImmediatePropagation;
@end

#endif
