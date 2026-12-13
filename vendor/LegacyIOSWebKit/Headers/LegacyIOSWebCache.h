// LegacyIOSWebCache, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBCACHE_H
#define LEGACY_IOS_LEGACYIOSWEBCACHE_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebCache : NSObject

+ (void)initialize;
+ (id)statistics;
+ (void)empty;
+ (void)emptyInMemoryResources;
+ (void)sizeOfDeadResources:(int *)arg1;
+ (CGImageRef)imageForURL:(id)arg1;
+ (void)setDisabled:(BOOL)arg1;
+ (BOOL)isDisabled;
+ (void)clearCachedCredentials;
@end

#endif
