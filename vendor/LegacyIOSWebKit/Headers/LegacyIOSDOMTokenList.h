// LegacyIOSDOMTokenList, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMTOKENLIST_H
#define LEGACY_IOS_LEGACYIOSDOMTOKENLIST_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMTokenList : LegacyIOSDOMObject

@property (readonly, assign) unsigned int length;
@property (copy) NSString * value;

- (void)dealloc;
- (id)item:(unsigned int)arg1;
- (BOOL)contains:(id)arg1;
- (BOOL)toggle:(id)arg1 force:(BOOL)arg2;
@end

#endif
