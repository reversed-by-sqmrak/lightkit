// LegacyIOSWebCoreSharedBufferData, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBCORESHAREDBUFFERDATA_H
#define LEGACY_IOS_LEGACYIOSWEBCORESHAREDBUFFERDATA_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebCoreSharedBufferData : NSData

- (void)dealloc;
- (id)initWithDataSegment:(void *)arg1 position:(unsigned int)arg2 size:(unsigned int)arg3;
- (unsigned int)length;
- (void *)bytes;

+ (void)initialize;
@end

#endif
