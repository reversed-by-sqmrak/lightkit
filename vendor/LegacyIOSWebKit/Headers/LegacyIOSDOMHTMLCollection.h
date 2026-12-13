// LegacyIOSDOMHTMLCollection, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLCOLLECTION_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLCOLLECTION_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMHTMLCollection : LegacyIOSDOMObject

@property (readonly, assign) unsigned int length;

- (void)dealloc;
- (id)item:(unsigned int)arg1;
- (id)namedItem:(id)arg1;
- (id)tags:(id)arg1;
@end

#endif
