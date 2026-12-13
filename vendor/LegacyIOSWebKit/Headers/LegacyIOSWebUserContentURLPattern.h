// LegacyIOSWebUserContentURLPattern, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBUSERCONTENTURLPATTERN_H
#define LEGACY_IOS_LEGACYIOSWEBUSERCONTENTURLPATTERN_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebUserContentURLPattern : NSObject

- (id)initWithPatternString:(id)arg1;
- (void)dealloc;
- (BOOL)isValid;
- (id)scheme;
- (id)host;
- (BOOL)matchesSubdomains;
- (BOOL)matchesURL:(id)arg1;
@end

#endif
