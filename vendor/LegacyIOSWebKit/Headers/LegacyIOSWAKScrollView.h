// LegacyIOSWAKScrollView, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWAKSCROLLVIEW_H
#define LEGACY_IOS_LEGACYIOSWAKSCROLLVIEW_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWAKView.h"
#import "LegacyIOSWebCoreFrameScrollView.h"

@interface LegacyIOSWAKScrollView : LegacyIOSWAKView <LegacyIOSWebCoreFrameScrollView>

@property (nonatomic, assign) id delegate;

- (id)initWithFrame:(CGRect)arg1;
- (void)dealloc;
- (BOOL)_selfHandleEvent:(id)arg1;
- (void)setHasVerticalScroller:(BOOL)arg1;
- (BOOL)hasVerticalScroller;
- (void)setHasHorizontalScroller:(BOOL)arg1;
- (BOOL)hasHorizontalScroller;
- (CGRect)documentVisibleRect;
- (void)setDocumentView:(id)arg1;
- (id)documentView;
- (id)contentView;
- (void)setDrawsBackground:(BOOL)arg1;
- (BOOL)drawsBackground;
- (void)setLineScroll:(float)arg1;
- (float)verticalLineScroll;
- (float)horizontalLineScroll;
- (void)reflectScrolledClipView:(id)arg1;
- (void)drawRect:(CGRect)arg1;
- (void)setHorizontalScrollingMode:(unsigned char)arg1;
- (void)setVerticalScrollingMode:(unsigned char)arg1;
- (void)setScrollingMode:(unsigned char)arg1;
- (unsigned char)horizontalScrollingMode;
- (unsigned char)verticalScrollingMode;
- (void)setScrollingModes:(unsigned char)arg1 vertical:(unsigned char)arg2 andLock:(BOOL)arg3;
- (void)scrollingModes:(unsigned char *)arg1 vertical:(unsigned char *)arg2;
- (void)setScrollBarsSuppressed:(BOOL)arg1 repaintOnUnsuppress:(BOOL)arg2;
- (void)setScrollOrigin:(CGPoint)arg1 updatePositionAtAll:(BOOL)arg2 immediately:(BOOL)arg3;
- (CGPoint)scrollOrigin;
- (void)scrollPoint:(CGPoint)arg1;
- (void)scrollWheel:(id)arg1;
- (CGRect)unobscuredContentRect;
- (CGRect)exposedContentRect;
- (void)setActualScrollPosition:(CGPoint)arg1;
- (id)description;
- (BOOL)inProgrammaticScroll;
- (void)_adjustScrollers;
@end

#endif
