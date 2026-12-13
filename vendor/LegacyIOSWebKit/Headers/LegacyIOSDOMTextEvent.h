// LegacyIOSDOMTextEvent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMTEXTEVENT_H
#define LEGACY_IOS_LEGACYIOSDOMTEXTEVENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMUIEvent.h"

@interface LegacyIOSDOMTextEvent : LegacyIOSDOMUIEvent

@property (readonly, copy) NSString * data;

- (void)initTextEvent:(id)arg1 canBubbleArg:(BOOL)arg2 cancelableArg:(BOOL)arg3 viewArg:(id)arg4 dataArg:(id)arg5;
@end

#endif
