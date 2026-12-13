// WebTextIndicatorLayer, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBTEXTINDICATORLAYER_H
#define LEGACY_IOS_WEBTEXTINDICATORLAYER_H

#import "LegacyIOSWebKitTypes.h"

@interface WebTextIndicatorLayer : CALayer

@property (nonatomic, assign, getter=isFadingOut) BOOL fadingOut;

- (void)updateWithFrame:(CGRect)arg1 textIndicator:(void *)arg2 margin:(CGSize)arg3 offset:(CGPoint)arg4 updatingIndicator:(BOOL)arg5;
- (double)_animationDuration;
- (BOOL)hasCompletedAnimation;
- (void)present;
- (void)hideWithCompletionHandler:(id /* block */)arg1;
- (void)setAnimationProgress:(float)arg1;
@end

#endif
