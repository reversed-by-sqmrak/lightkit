// LegacyIOSWAKWindow, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWAKWINDOW_H
#define LEGACY_IOS_LEGACYIOSWAKWINDOW_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWAKResponder.h"

@interface LegacyIOSWAKWindow : LegacyIOSWAKResponder

@property (nonatomic, assign) BOOL useOrientationDependentFontAntialiasing;
@property (nonatomic, assign) CGImageRef contentReplacementImage;

- (id)initWithLayer:(id)arg1;
- (id)initWithFrame:(CGRect)arg1;
- (void)dealloc;
- (void)setContentView:(id)arg1;
- (id)contentView;
- (void)close;
- (id)firstResponder;
- (id)_newFirstResponderAfterResigning;
- (CGPoint)convertBaseToScreen:(CGPoint)arg1;
- (CGPoint)convertScreenToBase:(CGPoint)arg1;
- (CGRect)convertRectToScreen:(CGRect)arg1;
- (CGRect)convertRectFromScreen:(CGRect)arg1;
- (BOOL)isKeyWindow;
- (void)makeKeyWindow;
- (BOOL)isVisible;
- (void)setVisible:(BOOL)arg1;
- (unsigned int)keyViewSelectionDirection;
- (BOOL)resignFirstResponder;
- (BOOL)makeFirstResponder:(id)arg1;
- (void)setFrame:(CGRect)arg1 display:(BOOL)arg2;
- (CGRect)frame;
- (void)setContentRect:(CGRect)arg1;
- (void)setScreenSize:(CGSize)arg1;
- (CGSize)screenSize;
- (void)setAvailableScreenSize:(CGSize)arg1;
- (CGSize)availableScreenSize;
- (void)setScreenScale:(float)arg1;
- (float)screenScale;
- (void)setRootLayer:(id)arg1;
- (id)rootLayer;
- (void)sendEvent:(id)arg1;
- (void)sendEventSynchronously:(id)arg1;
- (void)sendMouseMoveEvent:(id)arg1 contentChange:(int *)arg2;
- (void)setExposedScrollViewRect:(CGRect)arg1;
- (CGRect)exposedScrollViewRect;
- (void)layoutTiles;
- (void)layoutTilesNow;
- (void)layoutTilesNowForRect:(CGRect)arg1;
- (void)setNeedsDisplay;
- (void)setNeedsDisplayInRect:(CGRect)arg1;
- (BOOL)tilesOpaque;
- (void)setTilesOpaque:(BOOL)arg1;
- (void)setIsInSnapshottingPaint:(BOOL)arg1;
- (BOOL)isInSnapshottingPaint;
- (void)setEntireWindowVisibleForTesting:(BOOL)arg1;
- (CGRect)_visibleRectRespectingMasksToBounds:(BOOL)arg1;
- (CGRect)visibleRect;
- (CGRect)extendedVisibleRect;
- (void)removeAllNonVisibleTiles;
- (void)removeAllTiles;
- (void)removeForegroundTiles;
- (void)setTilingMode:(int)arg1;
- (int)tilingMode;
- (void)setTilingDirection:(int)arg1;
- (int)tilingDirection;
- (void)setZoomedOutTileScale:(float)arg1;
- (float)zoomedOutTileScale;
- (void)setCurrentTileScale:(float)arg1;
- (float)currentTileScale;
- (void)setKeepsZoomedOutTiles:(BOOL)arg1;
- (BOOL)keepsZoomedOutTiles;
- (void *)tileCache;
- (void)displayRect:(CGRect)arg1;
- (void)willRotate;
- (void)didRotate;
- (id)hostLayer;
- (void)dumpTiles;
- (id)description;
- (id)recursiveDescription;

+ (void)setOrientationProvider:(id)arg1;
+ (BOOL)hasLandscapeOrientation;
+ (id)currentEvent;
@end

#endif
