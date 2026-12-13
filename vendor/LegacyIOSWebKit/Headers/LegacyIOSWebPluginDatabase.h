// LegacyIOSWebPluginDatabase, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBPLUGINDATABASE_H
#define LEGACY_IOS_LEGACYIOSWEBPLUGINDATABASE_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebPluginDatabase : NSObject

- (id)_plugInPaths;
- (void)_addPlugin:(id)arg1;
- (void)_removePlugin:(id)arg1;
- (id)_scanForNewPlugins;
- (id)pluginForMIMEType:(id)arg1;
- (id)pluginForExtension:(id)arg1;
- (id)plugins;
- (void)setPlugInPaths:(id)arg1;
- (void)close;
- (id)init;
- (void)dealloc;
- (void)refresh;
- (BOOL)isMIMETypeRegistered:(id)arg1;
- (void)addPluginInstanceView:(id)arg1;
- (void)removePluginInstanceView:(id)arg1;
- (void)removePluginInstanceViewsFor:(id)arg1;
- (void)destroyAllPluginInstanceViews;

+ (id)_defaultPlugInPaths;
+ (id)sharedDatabase;
+ (id)sharedDatabaseIfExists;
+ (void)closeSharedDatabase;
+ (void)setAdditionalWebPlugInPaths:(id)arg1;
@end

#endif
