// LegacyIOSWebCoreStatistics, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBCORESTATISTICS_H
#define LEGACY_IOS_LEGACYIOSWEBCORESTATISTICS_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebCoreStatistics : NSObject

+ (id)statistics;
+ (unsigned long)javaScriptObjectsCount;
+ (unsigned long)javaScriptGlobalObjectsCount;
+ (unsigned long)javaScriptProtectedObjectsCount;
+ (unsigned long)javaScriptProtectedGlobalObjectsCount;
+ (id)javaScriptProtectedObjectTypeCounts;
+ (id)javaScriptObjectTypeCounts;
+ (void)garbageCollectJavaScriptObjects;
+ (void)garbageCollectJavaScriptObjectsOnAlternateThreadForDebugging:(BOOL)arg1;
+ (void)setJavaScriptGarbageCollectorTimerEnabled:(BOOL)arg1;
+ (unsigned long)iconPageURLMappingCount;
+ (unsigned long)iconRetainedPageURLCount;
+ (unsigned long)iconRecordCount;
+ (unsigned long)iconsWithDataCount;
+ (unsigned long)cachedFontDataCount;
+ (unsigned long)cachedFontDataInactiveCount;
+ (void)purgeInactiveFontData;
+ (unsigned long)glyphPageCount;
+ (BOOL)shouldPrintExceptions;
+ (void)setShouldPrintExceptions:(BOOL)arg1;
+ (void)emptyCache;
+ (void)setCacheDisabled:(BOOL)arg1;
+ (id)memoryStatistics;
+ (void)returnFreeMemoryToSystem;
+ (int)cachedPageCount;
+ (int)cachedFrameCount;
+ (int)autoreleasedPageCount;
+ (unsigned long)javaScriptNoGCAllowedObjectsCount;
+ (unsigned long)javaScriptReferencedObjectsCount;
+ (id)javaScriptRootObjectClasses;
+ (unsigned long)javaScriptInterpretersCount;
+ (id)javaScriptRootObjectTypeCounts;
@end

#endif
