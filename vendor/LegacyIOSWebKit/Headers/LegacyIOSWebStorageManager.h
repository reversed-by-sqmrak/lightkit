// LegacyIOSWebStorageManager, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBSTORAGEMANAGER_H
#define LEGACY_IOS_LEGACYIOSWEBSTORAGEMANAGER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebStorageManager : NSObject

- (id)init;
- (id)origins;
- (void)deleteAllOrigins;
- (void)deleteOrigin:(id)arg1;
- (unsigned long long)diskUsageForOrigin:(id)arg1;
- (void)syncLocalStorage;
- (void)syncFileSystemAndTrackerDatabase;

+ (id)sharedWebStorageManager;
+ (id)_storageDirectoryPath;
+ (void)setStorageDatabaseIdleInterval:(double)arg1;
+ (void)closeIdleLocalStorageDatabases;
@end

#endif
