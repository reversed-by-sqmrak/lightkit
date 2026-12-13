// LegacyIOSWebVisiblePosition, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBVISIBLEPOSITION_H
#define LEGACY_IOS_LEGACYIOSWEBVISIBLEPOSITION_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebVisiblePosition : NSObject

@property (nonatomic, assign) unsigned int affinity;

- (void)dealloc;
- (BOOL)isEqual:(id)arg1;
- (int)compare:(id)arg1;
- (int)distanceFromPosition:(id)arg1;
- (id)description;
- (BOOL)textDirection;
- (BOOL)directionIsDownstream:(int)arg1;
- (id)positionByMovingInDirection:(int)arg1 amount:(unsigned long)arg2 withAffinityDownstream:(BOOL)arg3;
- (id)positionByMovingInDirection:(int)arg1 amount:(unsigned long)arg2;
- (BOOL)atBoundaryOfGranularity:(int)arg1 inDirection:(int)arg2;
- (id)positionOfNextBoundaryOfGranularity:(int)arg1 inDirection:(int)arg2;
- (BOOL)withinTextUnitOfGranularity:(int)arg1 inDirectionIfAtBoundary:(int)arg2;
- (id)enclosingTextUnitOfGranularity:(int)arg1 inDirectionIfAtBoundary:(int)arg2;
- (id)positionAtStartOrEndOfWord;
- (BOOL)isEditable;
- (BOOL)requiresContextForWordBoundary;
- (BOOL)atAlphaNumericBoundaryInDirection:(int)arg1;
- (id)enclosingRangeWithDictationPhraseAlternatives:(id *)arg1;
- (id)enclosingRangeWithCorrectionIndicator;
@end

#endif
