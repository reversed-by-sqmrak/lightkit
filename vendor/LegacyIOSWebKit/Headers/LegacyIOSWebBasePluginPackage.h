// LegacyIOSWebBasePluginPackage, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBBASEPLUGINPACKAGE_H
#define LEGACY_IOS_LEGACYIOSWEBBASEPLUGINPACKAGE_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebBasePluginPackage : NSObject

- (id)initWithPath:(id)arg1;
- (void)unload;
- (void)createPropertyListFile;
- (id)pListForPath:(id)arg1 createFile:(BOOL)arg2;
- (id)_objectForInfoDictionaryKey:(id)arg1;
- (BOOL)getPluginInfoFromPLists;
- (BOOL)load;
- (void)dealloc;
- (void *)path;
- (void *)pluginInfo;
- (BOOL)supportsExtension:(void *)arg1;
- (BOOL)supportsMIMEType:(void *)arg1;
- (id)MIMETypeForExtension:(void *)arg1;
- (BOOL)isQuickTimePlugIn;
- (BOOL)isJavaPlugIn;
- (BOOL)isNativeLibraryData:(id)arg1;
- (unsigned long)versionNumber;
- (void)wasAddedToPluginDatabase:(id)arg1;
- (void)wasRemovedFromPluginDatabase:(id)arg1;

+ (void)initialize;
+ (id)pluginWithPath:(id)arg1;
@end

#endif
