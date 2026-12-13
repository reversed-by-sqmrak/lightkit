// LegacyIOSWAKView, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWAKVIEW_H
#define LEGACY_IOS_LEGACYIOSWAKVIEW_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWAKResponder.h"

@interface LegacyIOSWAKView : LegacyIOSWAKResponder

- (BOOL)accessibilityIsIgnored;
- (void)handleEvent:(id)arg1;
- (BOOL)_selfHandleEvent:(id)arg1;
- (id)nextResponder;
- (BOOL)_handleResponderCall:(int)arg1;
- (id)_initWithViewRef:(struct _WKView *)arg1;
- (id)init;
- (id)initWithFrame:(CGRect)arg1;
- (void)dealloc;
- (id)window;
- (struct _WKView *)_viewRef;
- (id)_subviewReferences;
- (id)subviews;
- (id)superview;
- (id)lastScrollableAncestor;
- (void)addSubview:(id)arg1;
- (void)willRemoveSubview:(id)arg1;
- (void)removeFromSuperview;
- (void)viewDidMoveToWindow;
- (void)frameSizeChanged;
- (void)setNeedsDisplay:(BOOL)arg1;
- (void)setNeedsDisplayInRect:(CGRect)arg1;
- (BOOL)needsDisplay;
- (void)display;
- (void)displayIfNeeded;
- (void)drawRect:(CGRect)arg1;
- (void)viewWillDraw;
- (CGRect)bounds;
- (CGRect)frame;
- (void)setFrame:(CGRect)arg1;
- (void)setFrameOrigin:(CGPoint)arg1;
- (void)setFrameSize:(CGSize)arg1;
- (void)setBoundsSize:(CGSize)arg1;
- (void)setBoundsOrigin:(CGPoint)arg1;
- (void)_lockFocusViewInContext:(CGContextRef)arg1;
- (void)_unlockFocusViewInContext:(CGContextRef)arg1;
- (void)_drawRect:(CGRect)arg1 context:(CGContextRef)arg2 lockFocus:(BOOL)arg3;
- (void)displayRect:(CGRect)arg1;
- (void)displayRectIgnoringOpacity:(CGRect)arg1;
- (void)displayRectIgnoringOpacity:(CGRect)arg1 inContext:(CGContextRef)arg2;
- (CGRect)visibleRect;
- (CGPoint)convertPoint:(CGPoint)arg1 toView:(id)arg2;
- (CGPoint)convertPoint:(CGPoint)arg1 fromView:(id)arg2;
- (CGSize)convertSize:(CGSize)arg1 toView:(id)arg2;
- (CGRect)convertRect:(CGRect)arg1 fromView:(id)arg2;
- (CGRect)convertRect:(CGRect)arg1 toView:(id)arg2;
- (void)lockFocus;
- (void)unlockFocus;
- (id)hitTest:(CGPoint)arg1;
- (void)setHidden:(BOOL)arg1;
- (BOOL)isDescendantOf:(id)arg1;
- (BOOL)isHiddenOrHasHiddenAncestor;
- (BOOL)mouse:(CGPoint)arg1 inRect:(CGRect)arg2;
- (BOOL)needsPanelToBecomeKey;
- (void)setNextKeyView:(id)arg1;
- (id)previousValidKeyView;
- (id)nextKeyView;
- (id)nextValidKeyView;
- (id)previousKeyView;
- (void)invalidateGState;
- (void)releaseGState;
- (BOOL)inLiveResize;
- (void)setAutoresizingMask:(unsigned int)arg1;
- (unsigned int)autoresizingMask;
- (void)scrollPoint:(CGPoint)arg1;
- (BOOL)scrollRectToVisible:(CGRect)arg1;
- (void)setNeedsLayout:(BOOL)arg1;
- (void)layout;
- (void)layoutIfNeeded;
- (void)setScale:(float)arg1;
- (float)scale;
- (void)_setDrawsOwnDescendants:(BOOL)arg1;
- (id)description;
- (void)_appendDescriptionToString:(id)arg1 atLevel:(int)arg2;

+ (id)_wrapperForViewRef:(struct _WKView *)arg1;
+ (id)focusView;
+ (void)_setInterpolationQuality:(int)arg1;
@end

#endif
