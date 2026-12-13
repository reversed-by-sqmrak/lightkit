// LegacyIOSDOMProgressEvent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMPROGRESSEVENT_H
#define LEGACY_IOS_LEGACYIOSDOMPROGRESSEVENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMEvent.h"

@interface LegacyIOSDOMProgressEvent : LegacyIOSDOMEvent

@property (readonly, assign) BOOL lengthComputable;
@property (readonly, assign) unsigned long long loaded;
@property (readonly, assign) unsigned long long total;
@end

#endif
