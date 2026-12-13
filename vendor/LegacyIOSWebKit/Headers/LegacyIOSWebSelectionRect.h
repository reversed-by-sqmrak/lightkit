// LegacyIOSWebSelectionRect, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBSELECTIONRECT_H
#define LEGACY_IOS_LEGACYIOSWEBSELECTIONRECT_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebSelectionRect : NSObject <NSCopying>

@property (nonatomic, assign) CGRect rect;
@property (nonatomic, assign) int writingDirection;
@property (nonatomic, assign) BOOL isLineBreak;
@property (nonatomic, assign) BOOL isFirstOnLine;
@property (nonatomic, assign) BOOL isLastOnLine;
@property (nonatomic, assign) BOOL containsStart;
@property (nonatomic, assign) BOOL containsEnd;
@property (nonatomic, assign) BOOL isInFixedPosition;
@property (nonatomic, assign) BOOL isHorizontal;

- (id)init;
- (id)copyWithZone:(NSZone *)arg1;
- (id)description;

+ (id)selectionRect;
+ (CGRect)startEdge:(id)arg1;
+ (CGRect)endEdge:(id)arg1;
@end

#endif
