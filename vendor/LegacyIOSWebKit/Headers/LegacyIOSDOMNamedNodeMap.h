// LegacyIOSDOMNamedNodeMap, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMNAMEDNODEMAP_H
#define LEGACY_IOS_LEGACYIOSDOMNAMEDNODEMAP_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMNamedNodeMap : LegacyIOSDOMObject

@property (readonly, assign) unsigned int length;

- (id)getNamedItemNS:(id)arg1 :(id)arg2;
- (id)removeNamedItemNS:(id)arg1 :(id)arg2;
- (void)dealloc;
- (id)getNamedItem:(id)arg1;
- (id)setNamedItem:(id)arg1;
- (id)removeNamedItem:(id)arg1;
- (id)item:(unsigned int)arg1;
- (id)getNamedItemNS:(id)arg1 localName:(id)arg2;
- (id)setNamedItemNS:(id)arg1;
- (id)removeNamedItemNS:(id)arg1 localName:(id)arg2;
@end

#endif
