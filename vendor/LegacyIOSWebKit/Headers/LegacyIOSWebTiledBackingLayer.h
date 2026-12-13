// LegacyIOSWebTiledBackingLayer, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBTILEDBACKINGLAYER_H
#define LEGACY_IOS_LEGACYIOSWEBTILEDBACKINGLAYER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebTiledBackingLayer : CALayer

- (id)init;
- (void)dealloc;
- (void *)createTileController:(void *)arg1;
- (id)actionForKey:(id)arg1;
- (void)setBounds:(CGRect)arg1;
- (void)setOpaque:(BOOL)arg1;
- (BOOL)isOpaque;
- (void)setNeedsDisplay;
- (void)setNeedsDisplayInRect:(CGRect)arg1;
- (void)setDrawsAsynchronously:(BOOL)arg1;
- (BOOL)drawsAsynchronously;
- (void)setContentsFormat:(unsigned char)arg1;
- (unsigned char)contentsFormat;
- (void)setContentsScale:(float)arg1;
- (float)contentsScale;
- (void *)tiledBacking;
- (void)invalidate;
- (void)setBorderColor:(CGColorRef)arg1;
- (void)setBorderWidth:(float)arg1;
@end

#endif
