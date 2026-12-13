// LegacyIOSWebArchive, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBARCHIVE_H
#define LEGACY_IOS_LEGACYIOSWEBARCHIVE_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebArchive : NSObject <NSCoding, NSCopying>

@property (nonatomic, readonly, assign) LegacyIOSWebResource * mainResource;
@property (nonatomic, readonly, copy) NSArray * subresources;
@property (nonatomic, readonly, copy) NSArray * subframeArchives;
@property (nonatomic, readonly, copy) NSData * data;

- (id)_initWithCoreLegacyWebArchive:(void *)arg1;
- (void *)_coreLegacyWebArchive;
- (id)init;
- (id)initWithMainResource:(id)arg1 subresources:(id)arg2 subframeArchives:(id)arg3;
- (id)initWithData:(id)arg1;
- (id)initWithCoder:(id)arg1;
- (void)encodeWithCoder:(id)arg1;
- (void)dealloc;
- (id)copyWithZone:(NSZone *)arg1;
@end

#endif
