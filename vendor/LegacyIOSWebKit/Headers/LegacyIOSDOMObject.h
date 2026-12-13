// LegacyIOSDOMObject, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMOBJECT_H
#define LEGACY_IOS_LEGACYIOSDOMOBJECT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWebScriptObject.h"

@interface LegacyIOSDOMObject : LegacyIOSWebScriptObject <NSCopying>

@property (readonly, assign) LegacyIOSDOMStyleSheet * sheet;

- (id)init;
- (void)dealloc;
- (id)copyWithZone:(NSZone *)arg1;
@end

#endif
