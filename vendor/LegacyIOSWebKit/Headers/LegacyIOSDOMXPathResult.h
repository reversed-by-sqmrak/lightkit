// LegacyIOSDOMXPathResult, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMXPATHRESULT_H
#define LEGACY_IOS_LEGACYIOSDOMXPATHRESULT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMXPathResult : LegacyIOSDOMObject

@property (readonly, assign) unsigned short resultType;
@property (readonly, assign) double numberValue;
@property (readonly, copy) NSString * stringValue;
@property (readonly, assign) BOOL booleanValue;
@property (readonly, assign) LegacyIOSDOMNode * singleNodeValue;
@property (readonly, assign) BOOL invalidIteratorState;
@property (readonly, assign) unsigned int snapshotLength;

- (void)dealloc;
- (id)iterateNext;
- (id)snapshotItem:(unsigned int)arg1;
@end

#endif
