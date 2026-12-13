// LegacyIOSDOMHTMLOptionsCollection, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLOPTIONSCOLLECTION_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLOPTIONSCOLLECTION_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMHTMLOptionsCollection : LegacyIOSDOMObject

@property (assign) int selectedIndex;
@property (assign) unsigned int length;

- (void)dealloc;
- (id)namedItem:(id)arg1;
- (void)add:(id)arg1 index:(unsigned int)arg2;
- (void)remove:(unsigned int)arg1;
- (id)item:(unsigned int)arg1;
@end

#endif
