// LegacyIOSDOMOverflowEvent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMOVERFLOWEVENT_H
#define LEGACY_IOS_LEGACYIOSDOMOVERFLOWEVENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMEvent.h"

@interface LegacyIOSDOMOverflowEvent : LegacyIOSDOMEvent

@property (readonly, assign) unsigned short orient;
@property (readonly, assign) BOOL horizontalOverflow;
@property (readonly, assign) BOOL verticalOverflow;

- (void)initOverflowEvent:(unsigned short)arg1 horizontalOverflow:(BOOL)arg2 verticalOverflow:(BOOL)arg3;
@end

#endif
