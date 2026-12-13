// WebSimpleLayer, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBSIMPLELAYER_H
#define LEGACY_IOS_WEBSIMPLELAYER_H

#import "LegacyIOSWebKitTypes.h"

@interface WebSimpleLayer : CALayer

@property (nonatomic, readonly, assign) BOOL isRenderingInContext;

- (void)renderInContext:(CGContextRef)arg1;
- (id)actionForKey:(id)arg1;
- (void)setNeedsDisplay;
- (void)setNeedsDisplayInRect:(CGRect)arg1;
- (void)display;
- (void)drawInContext:(CGContextRef)arg1;
@end

#endif
