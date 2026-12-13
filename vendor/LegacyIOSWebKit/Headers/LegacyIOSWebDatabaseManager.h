// LegacyIOSWebDatabaseManager, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBDATABASEMANAGER_H
#define LEGACY_IOS_LEGACYIOSWEBDATABASEMANAGER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebDatabaseManager : NSObject

- (id)init;
- (id)origins;
- (id)databasesWithOrigin:(id)arg1;
- (id)detailsForDatabase:(id)arg1 withOrigin:(id)arg2;
- (void)deleteAllDatabases;
- (BOOL)deleteOrigin:(id)arg1;
- (BOOL)deleteDatabase:(id)arg1 withOrigin:(id)arg2;
- (void)deleteAllIndexedDatabases;

+ (id)sharedWebDatabaseManager;
+ (void)removeEmptyDatabaseFiles;
+ (void)scheduleEmptyDatabaseRemoval;
@end

#endif
