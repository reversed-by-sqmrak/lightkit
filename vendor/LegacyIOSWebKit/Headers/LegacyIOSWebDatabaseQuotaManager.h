// LegacyIOSWebDatabaseQuotaManager, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBDATABASEQUOTAMANAGER_H
#define LEGACY_IOS_LEGACYIOSWEBDATABASEQUOTAMANAGER_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWebQuotaManager.h"

@interface LegacyIOSWebDatabaseQuotaManager : NSObject <LegacyIOSWebQuotaManager>

- (id)initWithOrigin:(id)arg1;
- (id)origin;
- (unsigned long long)usage;
- (unsigned long long)quota;
- (void)setQuota:(unsigned long long)arg1;
@end

#endif
