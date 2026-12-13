// LegacyIOSWebBackForwardList, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBBACKFORWARDLIST_H
#define LEGACY_IOS_LEGACYIOSWEBBACKFORWARDLIST_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebBackForwardList : NSObject

@property (nonatomic, readonly, assign) LegacyIOSWebHistoryItem * backItem;
@property (nonatomic, readonly, assign) LegacyIOSWebHistoryItem * currentItem;
@property (nonatomic, readonly, assign) LegacyIOSWebHistoryItem * forwardItem;
@property (nonatomic, assign) int capacity;
@property (nonatomic, readonly, assign) int backListCount;
@property (nonatomic, readonly, assign) int forwardListCount;

- (id)initWithBackForwardList:(void *)arg1;
- (id)init;
- (void)dealloc;
- (void)_close;
- (void)addItem:(id)arg1;
- (void)removeItem:(id)arg1;
- (id)dictionaryRepresentation;
- (void)setToMatchDictionaryRepresentation:(id)arg1;
- (BOOL)containsItem:(id)arg1;
- (void)goBack;
- (void)goForward;
- (void)goToItem:(id)arg1;
- (id)backListWithLimit:(int)arg1;
- (id)forwardListWithLimit:(int)arg1;
- (id)description;
- (void)setPageCacheSize:(unsigned int)arg1;
- (unsigned int)pageCacheSize;
- (id)itemAtIndex:(int)arg1;

+ (void)initialize;
@end

#endif
