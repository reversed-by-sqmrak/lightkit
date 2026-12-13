// LegacyIOSWebAccessibilityTextMarker, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBACCESSIBILITYTEXTMARKER_H
#define LEGACY_IOS_LEGACYIOSWEBACCESSIBILITYTEXTMARKER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebAccessibilityTextMarker : NSObject

- (id)initWithTextMarker:(struct TextMarkerData *)arg1 cache:(void *)arg2;
- (id)initWithData:(id)arg1 cache:(void *)arg2;
- (id)initWithData:(id)arg1 accessibilityObject:(id)arg2;
- (id)dataRepresentation;
- (BOOL)isIgnored;
- (id)description;
- (TextMarkerData)textMarkerData;

+ (id)textMarkerWithVisiblePosition:(void *)arg1 cache:(void *)arg2;
+ (id)textMarkerWithCharacterOffset:(void *)arg1 cache:(void *)arg2;
+ (id)startOrEndTextMarkerForRange:(void *)arg1 isStart:(BOOL)arg2 cache:(void *)arg3;
@end

#endif
