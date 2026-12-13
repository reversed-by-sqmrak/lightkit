// LegacyTileLayer, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYTILELAYER_H
#define LEGACY_IOS_LEGACYTILELAYER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyTileLayer : CALayer

@property (nonatomic, assign) unsigned int paintCount;
@property (nonatomic, assign) void * tileGrid;
@property (nonatomic, readonly, assign) BOOL isRenderingInContext;

- (void)setNeedsDisplayInRect:(CGRect)arg1;
- (void)layoutSublayers;
- (void)renderInContext:(CGContextRef)arg1;
- (void)drawInContext:(CGContextRef)arg1;
- (id)actionForKey:(id)arg1;
@end

#endif
