// LegacyIOSWebHistoryItem, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBHISTORYITEM_H
#define LEGACY_IOS_LEGACYIOSWEBHISTORYITEM_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebHistoryItem : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString * originalURLString;
@property (nonatomic, readonly, copy) NSString * URLString;
@property (nonatomic, readonly, copy) NSString * title;
@property (nonatomic, readonly, assign) double lastVisitedTimeInterval;
@property (nonatomic, copy) NSString * alternateTitle;

- (id)initWithURL:(id)arg1 title:(id)arg2;
- (id)dictionaryRepresentation;
- (id)dictionaryRepresentationIncludingChildren:(BOOL)arg1;
- (id)target;
- (BOOL)isTargetItem;
- (id)RSSFeedReferrer;
- (void)setRSSFeedReferrer:(id)arg1;
- (id)children;
- (id)URL;
- (BOOL)lastVisitWasFailure;
- (id)_redirectURLs;
- (void)_setScale:(float)arg1 isInitial:(BOOL)arg2;
- (float)_scale;
- (BOOL)_scaleIsInitial;
- (id)_viewportArguments;
- (void)_setViewportArguments:(id)arg1;
- (CGPoint)_scrollPoint;
- (void)_setScrollPoint:(CGPoint)arg1;
- (BOOL)_isInBackForwardCache;
- (BOOL)_hasCachedPageExpired;
- (id)init;
- (id)initWithURLString:(id)arg1 title:(id)arg2 lastVisitedTimeInterval:(double)arg3;
- (void)dealloc;
- (id)copyWithZone:(NSZone *)arg1;
- (unsigned int)hash;
- (BOOL)isEqual:(id)arg1;
- (id)description;
- (id)initWithURLString:(id)arg1 title:(id)arg2 displayTitle:(id)arg3 lastVisitedTimeInterval:(double)arg4;
- (id)initWithWebCoreHistoryItem:(void *)arg1;
- (void)setTitle:(id)arg1;
- (void)setViewState:(id)arg1;
- (id)initFromDictionaryRepresentation:(id)arg1;
- (CGPoint)scrollPoint;
- (void)_visitedWithTitle:(id)arg1;

+ (void)initialize;
+ (id)entryWithURL:(id)arg1;
@end

#endif
