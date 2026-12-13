// LegacyIOSDOMMediaList, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMMEDIALIST_H
#define LEGACY_IOS_LEGACYIOSDOMMEDIALIST_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMMediaList : LegacyIOSDOMObject

@property (copy) NSString * mediaText;
@property (readonly, assign) unsigned int length;

- (void)dealloc;
- (id)item:(unsigned int)arg1;
- (void)deleteMedium:(id)arg1;
- (void)appendMedium:(id)arg1;
@end

#endif
