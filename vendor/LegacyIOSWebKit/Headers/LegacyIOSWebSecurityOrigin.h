// LegacyIOSWebSecurityOrigin, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBSECURITYORIGIN_H
#define LEGACY_IOS_LEGACYIOSWEBSECURITYORIGIN_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebSecurityOrigin : NSObject

- (unsigned long long)usage;
- (unsigned long long)quota;
- (void)setQuota:(unsigned long long)arg1;
- (id)databaseQuotaManager;
- (id)_initWithWebCoreSecurityOrigin:(void *)arg1;
- (id)_initWithString:(id)arg1;
- (void *)_core;
- (id)initWithURL:(id)arg1;
- (id)protocol;
- (id)host;
- (id)databaseIdentifier;
- (id)toString;
- (id)stringValue;
- (unsigned short)port;
- (BOOL)isEqual:(id)arg1;
- (void)dealloc;

+ (id)webSecurityOriginFromDatabaseIdentifier:(id)arg1;
@end

#endif
