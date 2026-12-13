// LegacyIOSWebHistoryPrivate, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBHISTORYPRIVATE_H
#define LEGACY_IOS_LEGACYIOSWEBHISTORYPRIVATE_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebHistoryPrivate : NSObject

- (id)init;
- (BOOL)findKey:(long long *)arg1 forDay:(double)arg2;
- (void)insertItem:(id)arg1 forDateKey:(long long)arg2;
- (BOOL)removeItemFromDateCaches:(id)arg1;
- (BOOL)removeItemForURLString:(id)arg1;
- (void)addItemToDateCaches:(id)arg1;
- (id)visitedURL:(id)arg1 withTitle:(id)arg2;
- (BOOL)addItem:(id)arg1 discardDuplicate:(BOOL)arg2;
- (void)rebuildHistoryByDayIfNeeded:(id)arg1;
- (BOOL)removeItem:(id)arg1;
- (BOOL)removeItems:(id)arg1;
- (BOOL)removeAllItems;
- (void)addItems:(id)arg1;
- (id)orderedLastVisitedDays;
- (id)orderedItemsLastVisitedOnDay:(id)arg1;
- (id)itemForURLString:(id)arg1;
- (BOOL)containsURL:(id)arg1;
- (id)itemForURL:(id)arg1;
- (id)allItems;
- (void)setHistoryAgeInDaysLimit:(int)arg1;
- (int)historyAgeInDaysLimit;
- (void)setHistoryItemLimit:(int)arg1;
- (int)historyItemLimit;
- (id)ageLimitDate;
- (BOOL)loadHistoryGutsFromURL:(id)arg1 savedItemsCount:(int *)arg2 collectDiscardedItemsInto:(id)arg3 error:(id *)arg4;
- (BOOL)loadFromURL:(id)arg1 collectDiscardedItemsInto:(id)arg2 error:(id *)arg3;
- (id)data;
- (BOOL)saveToURL:(id)arg1 error:(id *)arg2;
- (void)addVisitedLinksToVisitedLinkStore:(void *)arg1;

+ (void)initialize;
@end

#endif
