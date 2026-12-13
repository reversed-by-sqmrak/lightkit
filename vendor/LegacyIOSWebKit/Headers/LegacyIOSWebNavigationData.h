// LegacyIOSWebNavigationData, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBNAVIGATIONDATA_H
#define LEGACY_IOS_LEGACYIOSWEBNAVIGATIONDATA_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebNavigationData : NSObject

- (id)initWithURLString:(id)arg1 title:(id)arg2 originalRequest:(id)arg3 response:(id)arg4 hasSubstituteData:(BOOL)arg5 clientRedirectSource:(id)arg6;
- (id)url;
- (id)title;
- (id)originalRequest;
- (id)response;
- (BOOL)hasSubstituteData;
- (id)clientRedirectSource;
- (void)dealloc;
@end

#endif
