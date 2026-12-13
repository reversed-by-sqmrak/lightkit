// LegacyIOSWebScriptWorld, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBSCRIPTWORLD_H
#define LEGACY_IOS_LEGACYIOSWEBSCRIPTWORLD_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebScriptWorld : NSObject

- (id)initWithWorld:(void *)arg1;
- (id)init;
- (void)unregisterWorld;
- (void)dealloc;

+ (id)findOrCreateWorld:(void *)arg1;
+ (id)standardWorld;
+ (id)world;
+ (id)scriptWorldForGlobalContext:(JSContextRef)arg1;
@end

#endif
