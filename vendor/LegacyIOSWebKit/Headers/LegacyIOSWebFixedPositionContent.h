// LegacyIOSWebFixedPositionContent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBFIXEDPOSITIONCONTENT_H
#define LEGACY_IOS_LEGACYIOSWEBFIXEDPOSITIONCONTENT_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebFixedPositionContent : NSObject

- (id)initWithWebView:(id)arg1;
- (void)dealloc;
- (void)retryViewportConstrainedLayerUpdateAfterContention;
- (void)scrollOrZoomChanged:(CGRect)arg1;
- (void)compositingLayerChangesCommitted;
- (void)overflowScrollPositionForLayer:(id)arg1 changedTo:(CGPoint)arg2;
- (id)legacyIOSViewportConstrainedDiagnostics;
- (void)didFinishScrollingOrZooming;
- (void)setViewportConstrainedLayers:(void *)arg1 stickyContainerMap:(void *)arg2;
- (BOOL)hasFixedOrStickyPositionLayers;
@end

#endif
