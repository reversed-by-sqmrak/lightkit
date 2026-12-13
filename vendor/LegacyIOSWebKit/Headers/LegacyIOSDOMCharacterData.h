// LegacyIOSDOMCharacterData, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMCHARACTERDATA_H
#define LEGACY_IOS_LEGACYIOSDOMCHARACTERDATA_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMNode.h"

@interface LegacyIOSDOMCharacterData : LegacyIOSDOMNode

@property (copy) NSString * data;
@property (readonly, assign) unsigned int length;

- (id)substringData:(unsigned int)arg1 :(unsigned int)arg2;
- (void)insertData:(unsigned int)arg1 :(id)arg2;
- (void)deleteData:(unsigned int)arg1 :(unsigned int)arg2;
- (void)replaceData:(unsigned int)arg1 :(unsigned int)arg2 :(id)arg3;
- (id)previousElementSibling;
- (id)nextElementSibling;
- (id)substringData:(unsigned int)arg1 length:(unsigned int)arg2;
- (void)appendData:(id)arg1;
- (void)insertData:(unsigned int)arg1 data:(id)arg2;
- (void)deleteData:(unsigned int)arg1 length:(unsigned int)arg2;
- (void)replaceData:(unsigned int)arg1 length:(unsigned int)arg2 data:(id)arg3;
- (void)remove;
@end

#endif
