// LegacyIOSWebFrameView, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBFRAMEVIEW_H
#define LEGACY_IOS_LEGACYIOSWEBFRAMEVIEW_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWAKView.h"
#import "LegacyIOSWebCoreFrameView.h"

@interface LegacyIOSWebFrameView : LegacyIOSWAKView <LegacyIOSWebCoreFrameView>

@property (nonatomic, readonly, assign) LegacyIOSWebFrame * webFrame;
@property (nonatomic, readonly, assign) LegacyIOSWAKView<LegacyIOSWebDocumentView> * documentView;
@property (nonatomic, assign) BOOL allowsScrolling;
@property (nonatomic, readonly, assign) BOOL documentViewShouldHandlePrint;

- (void)frameSizeChanged;
- (float)_area;
- (BOOL)_isScrollable;
- (id)_largestScrollableChild;
- (BOOL)_hasScrollBars;
- (id)_largestChildWithScrollBars;
- (id)_contentView;
- (Class)_customScrollViewClass;
- (id)_webView;
- (void)_setDocumentView:(id)arg1;
- (id)_makeDocumentViewForDataSource:(id)arg1;
- (void)_setWebFrame:(id)arg1;
- (id)_scrollView;
- (float)_verticalPageScrollDistance;
- (Class)_viewClassForMIMEType:(id)arg1;
- (void)_install;
- (void)_frameSizeChanged;
- (float)_verticalKeyboardScrollDistance;
- (id)initWithFrame:(CGRect)arg1;
- (void)dealloc;
- (BOOL)scrollView:(id)arg1 shouldScrollToPoint:(CGPoint)arg2;
- (BOOL)acceptsFirstResponder;
- (BOOL)becomeFirstResponder;
- (void)setNextKeyView:(id)arg1;
- (BOOL)isOpaque;
- (void)drawRect:(CGRect)arg1;
- (CGRect)visibleRect;
- (void)setFrameSize:(CGSize)arg1;
- (void)viewDidMoveToWindow;
- (BOOL)_scrollOverflowInDirection:(unsigned char)arg1 granularity:(unsigned char)arg2;
- (BOOL)_isVerticalDocument;
- (BOOL)_isFlippedDocument;
- (BOOL)_scrollToBeginningOfDocument;
- (BOOL)_scrollToEndOfDocument;
- (void)scrollToBeginningOfDocument:(id)arg1;
- (void)scrollToEndOfDocument:(id)arg1;
- (void)_goBack;
- (void)_goForward;
- (BOOL)_scrollVerticallyBy:(float)arg1;
- (BOOL)_scrollHorizontallyBy:(float)arg1;
- (float)_horizontalKeyboardScrollDistance;
- (float)_horizontalPageScrollDistance;
- (BOOL)_pageVertically:(BOOL)arg1;
- (BOOL)_pageHorizontally:(BOOL)arg1;
- (BOOL)_pageInBlockProgressionDirection:(BOOL)arg1;
- (BOOL)_scrollLineVertically:(BOOL)arg1;
- (BOOL)_scrollLineHorizontally:(BOOL)arg1;
- (void)scrollPageUp:(id)arg1;
- (void)scrollPageDown:(id)arg1;
- (void)scrollLineUp:(id)arg1;
- (void)scrollLineDown:(id)arg1;
- (BOOL)_firstResponderIsFormControl;
- (void)_forwardMouseEvent:(id)arg1;
- (void)mouseDown:(id)arg1;
- (void)mouseUp:(id)arg1;
- (void)keyDown:(id)arg1;
- (id)_webcore_effectiveFirstResponder;
- (void)printDocumentView;

+ (id)_viewTypesAllowImageTypeOmission:(BOOL)arg1;
+ (BOOL)_canShowMIMETypeAsHTML:(id)arg1;
+ (Class)_viewClassForMIMEType:(id)arg1 allowingPlugins:(BOOL)arg2;
@end

#endif
