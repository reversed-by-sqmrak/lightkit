// LegacyIOSWebHistory, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBHISTORY_H
#define LEGACY_IOS_LEGACYIOSWEBHISTORY_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebHistory : NSObject

@property (nonatomic, readonly, copy) NSArray * orderedLastVisitedDays;
@property (nonatomic, assign) int historyItemLimit;
@property (nonatomic, assign) int historyAgeInDaysLimit;

- (void)_visitedURL:(id)arg1 withTitle:(id)arg2 method:(id)arg3 wasFailure:(BOOL)arg4;
- (void)_addVisitedLinksToVisitedLinkStore:(void *)arg1;
- (id)_itemForURLString:(id)arg1;
- (id)allItems;
- (id)_data;
- (void)timeZoneChanged:(id)arg1;
- (id)init;
- (void)dealloc;
- (void)_sendNotification:(id)arg1 entries:(id)arg2;
- (void)removeItems:(id)arg1;
- (void)removeAllItems;
- (void)addItems:(id)arg1;
- (id)orderedItemsLastVisitedOnDay:(id)arg1;
- (BOOL)containsURL:(id)arg1;
- (id)itemForURL:(id)arg1;
- (BOOL)loadFromURL:(id)arg1 error:(id *)arg2;
- (BOOL)saveToURL:(id)arg1 error:(id *)arg2;

+ (void)_setVisitedLinkTrackingEnabled:(BOOL)arg1;
+ (void)_removeAllVisitedLinks;
+ (id)optionalSharedHistory;
+ (void)setOptionalSharedHistory:(id)arg1;
@end

#endif
