// LIBTextInteractionController.
#import "LIBTextInteractionController.h"
#import "LIBSelectionHandleView.h"
#import "LIBDiagnostics.h"

#import <QuartzCore/QuartzCore.h>
#import <dispatch/dispatch.h>
#import <math.h>

#import "LegacyIOSWebKit.h"

/* the port posts these by name but does not export the names; the app carries its own copies */
NSString *WebViewDidChangeSelectionNotification = @"WebViewDidChangeSelectionNotification";
NSString *WebViewDidChangeNotification = @"WebViewDidChangeNotification";

@protocol LIBTextInteractionMenuResponder <NSObject>
- (void)openLinkInNewTab:(id)url;
@end

static NSString *LIBSelectionStateName(int state)
{
    if (state == 1) {
        return @"caret";
    }
    if (state == 2) {
        return @"range";
    }
    return @"none";
}

static NSString *LIBGestureStateName(int state)
{
    switch (state) {
        case 0:
            return @"possible";
        case 1:
            return @"began";
        case 2:
            return @"changed";
        case 3:
            return @"ended";
        case 4:
            return @"cancelled";
        case 5:
            return @"failed";
        default:
            return @"unknown";
    }
}

static CGRect LIBSelectionEdgeRect(LegacyIOSWebSelectionRect *selectionRect, BOOL isStart)
{
    CGRect rect = CGRectZero;
    if (selectionRect != nil) {
        rect = [selectionRect rect];
    }
    BOOL horizontal = selectionRect != nil ? [selectionRect isHorizontal] : NO;
    BOOL rightToLeft = selectionRect != nil ? ([selectionRect writingDirection] == 1) : NO;
    if (horizontal) {
        if (!isStart) {
            rightToLeft = !rightToLeft;
        }
        if (rightToLeft) {
            CGFloat shift = rect.size.width - 1.0;
            if (shift <= 0.0) {
                shift = 0.0;
            }
            rect.origin.x = rect.origin.x + shift;
        }
        rect.size.width = 1.0;
    } else {
        if (!isStart) {
            rightToLeft = !rightToLeft;
        }
        if (rightToLeft) {
            CGFloat shift = rect.size.height - 1.0;
            if (shift <= 0.0) {
                shift = 0.0;
            }
            rect.origin.y = rect.origin.y + shift;
        }
        rect.size.height = 1.0;
    }
    return rect;
}

// the web thread block runs after this method returns, so the controller is
// retained until the main thread release lands
static void LIBRunTextInteractionOnWebThread(id target, dispatch_block_t work)
{
    [target retain];
    WebThreadRun(^{
        work();
        dispatch_async(dispatch_get_main_queue(), ^{
            [target release];
        });
    });
}

@implementation LIBTextInteractionController

- (id)initWithWebView:(id)webView documentHostView:(id)documentHostView menuResponder:(id)menuResponder
{
    self = [super init];
    if (self != nil) {
        _webView = webView;
        _documentHostView = documentHostView;
        _menuResponder = menuResponder;
        _visibleDocumentRect = documentHostView != nil ? [documentHostView bounds] : CGRectZero;
        _selectionBoundingRect = CGRectNull;
        _selectionState = 0;
        _selectionLayers = [[NSMutableArray alloc] init];
        UIView *view = [documentHostView superview];
        while (view != nil && ![view isKindOfClass:[UIScrollView class]]) {
            view = [view superview];
        }
        _containingScrollView = (UIScrollView *)view;
        _caretLayer = [[CALayer alloc] init];
        [_caretLayer setBackgroundColor:[[UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0] CGColor]];
        [_caretLayer setHidden:YES];
        [_caretLayer setOpacity:1.0];
        [[documentHostView layer] addSublayer:_caretLayer];
        _startHandleView = [[LIBSelectionHandleView alloc] initWithOwner:self representsStart:YES];
        _endHandleView = [[LIBSelectionHandleView alloc] initWithOwner:self representsStart:NO];
        [documentHostView addSubview:_startHandleView];
        [documentHostView addSubview:_endHandleView];
        _longPressRecognizer = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
        [_longPressRecognizer setMinimumPressDuration:0.5];
        [_longPressRecognizer setAllowableMovement:12.0];
        [_longPressRecognizer setCancelsTouchesInView:YES];
        [_longPressRecognizer setDelegate:self];
        [documentHostView addGestureRecognizer:_longPressRecognizer];
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"controller-init", 16,
                @"controller=%p documentHost=%p scrollView=%p visible=(%.2f,%.2f %.2fx%.2f) selectionLayerLimit=%lu retainedPool=%lu",
                self, _documentHostView, _containingScrollView,
                _visibleDocumentRect.origin.x, _visibleDocumentRect.origin.y,
                _visibleDocumentRect.size.width, _visibleDocumentRect.size.height,
                (unsigned long)128, (unsigned long)24);
        }
        NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
        [center addObserver:self selector:@selector(engineContentDidChange:) name:WebViewDidChangeSelectionNotification object:webView];
        [center addObserver:self selector:@selector(engineContentDidChange:) name:WebViewDidChangeNotification object:webView];
    }
    return self;
}

- (void)engineContentDidChange:(id)notification
{
    NSString *name = [notification name];
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(engineContentNameDidChangeOnMainThread:) withObject:name waitUntilDone:NO];
    } else {
        [self engineContentNameDidChangeOnMainThread:name];
    }
}

- (void)engineContentNameDidChangeOnMainThread:(id)name
{
    BOOL selectionChanged = [name isEqualToString:WebViewDidChangeSelectionNotification];
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, @"engine-content-change", 16,
            @"notification=%@ state=%@ refreshScheduled=%d selectionChanged=%d activeInteraction=%d",
            name, LIBSelectionStateName(_selectionState), (int)_refreshScheduled,
            (int)selectionChanged, (int)[self hasActiveTextInteraction]);
    }
    if (selectionChanged || [self hasActiveTextInteraction]) {
        [self scheduleCaretRefresh];
    }
}

- (BOOL)hasActiveTextInteraction
{
    if (_editableElementFocused || _selectionState != 0 || _showMenuAfterRefresh || _draggingSelection) {
        return YES;
    }
    return [[UIMenuController sharedMenuController] isMenuVisible];
}

- (void)scheduleCaretRefresh
{
    if (!_invalidated && !_refreshScheduled) {
        _refreshScheduled = YES;
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogRateLimitedInternal(4, @"caret-refresh-schedule", 16,
                @"state=%@ editableFocused=%d visible=(%.2f,%.2f %.2fx%.2f)",
                LIBSelectionStateName(_selectionState), (int)_editableElementFocused,
                _visibleDocumentRect.origin.x, _visibleDocumentRect.origin.y,
                _visibleDocumentRect.size.width, _visibleDocumentRect.size.height);
        }
        [self performSelector:@selector(refreshCaret) withObject:nil afterDelay:0.0];
    } else {
        if (!_invalidated) {
            _refreshAgain = YES;
        }
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogRateLimitedInternal(4, @"caret-refresh-skip", 32,
                @"invalidated=%d alreadyScheduled=%d refreshAgain=%d state=%@",
                (int)_invalidated, (int)_refreshScheduled, (int)_refreshAgain,
                LIBSelectionStateName(_selectionState));
        }
    }
}

- (void)refreshCaret
{
    if (_invalidated || _webView == nil || _documentHostView == nil) {
        _refreshScheduled = NO;
        _refreshAgain = NO;
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"caret-refresh-abort", 64,
                @"invalidated=%d webView=%p documentHost=%p",
                (int)_invalidated, _webView, _documentHostView);
        }
        [self hideCaret];
        [self hideSelectionChrome];
        return;
    }
    _refreshGeneration = _refreshGeneration + 1;
    unsigned int generation = _refreshGeneration;
    CGRect visibleRect = _visibleDocumentRect;
    CGRect hostBounds = [_documentHostView bounds];
    BOOL editableFocused = _editableElementFocused;
    LIBRunTextInteractionOnWebThread(self, ^{
        if (_invalidated || _webView == nil) {
            return;
        }
        LegacyIOSWebFrame *frame = [_webView _selectedOrMainFrame];
        BOOL frameAvailable = frame != nil;
        NSMutableArray *rects = [NSMutableArray array];
        CGRect boundingRect = CGRectNull;
        CGRect startEdge = CGRectNull;
        CGRect endEdge = CGRectNull;
        CGRect caretRect = CGRectNull;
        BOOL startIsHorizontal = YES;
        BOOL endIsHorizontal = YES;
        BOOL hasEditableSelection = NO;
        NSUInteger engineRectCount = 0;
        int state = 0;
        if (frame != nil) {
            [frame updateLayout];
            state = [frame selectionState];
            LegacyIOSWAKView *documentView = [[frame frameView] documentView];
            if (state == 2) {
                NSArray *selectionRects = [frame selectionRects];
                engineRectCount = [selectionRects count];
                CGRect visibleInset = visibleRect;
                if (CGRectIsNull(visibleInset) || CGRectIsEmpty(visibleInset)) {
                    visibleInset = hostBounds;
                }
                visibleInset = CGRectInset(visibleInset, -12.0, -12.0);
                for (LegacyIOSWebSelectionRect *selectionRect in selectionRects) {
                    CGRect rect = [selectionRect rect];
                    if (documentView != nil) {
                        rect = [documentView convertRect:rect toView:nil];
                    }
                    if (!CGRectIsNull(rect) && !CGRectIsInfinite(rect) && CGRectGetWidth(rect) > 0.0 && CGRectGetHeight(rect) > 0.0) {
                        if (CGRectIsNull(boundingRect)) {
                            boundingRect = rect;
                        } else {
                            boundingRect = CGRectUnion(boundingRect, rect);
                        }
                        if ([rects count] < 128) {
                            if (CGRectIntersectsRect(rect, visibleInset)) {
                                [rects addObject:[NSValue valueWithCGRect:rect]];
                            }
                        }
                    }
                    if ([selectionRect containsStart]) {
                        startEdge = LIBSelectionEdgeRect(selectionRect, YES);
                        if (documentView != nil) {
                            startEdge = [documentView convertRect:startEdge toView:nil];
                        }
                        startIsHorizontal = [selectionRect isHorizontal];
                    }
                    if ([selectionRect containsEnd]) {
                        endEdge = LIBSelectionEdgeRect(selectionRect, NO);
                        if (documentView != nil) {
                            endEdge = [documentView convertRect:endEdge toView:nil];
                        }
                        endIsHorizontal = [selectionRect isHorizontal];
                    }
                }
                if (CGRectIsNull(startEdge) && [selectionRects count] > 0) {
                    LegacyIOSWebSelectionRect *first = [selectionRects objectAtIndex:0];
                    startEdge = LIBSelectionEdgeRect(first, YES);
                    if (documentView != nil) {
                        startEdge = [documentView convertRect:startEdge toView:nil];
                    }
                    startIsHorizontal = [first isHorizontal];
                }
                if (CGRectIsNull(endEdge) && [selectionRects count] > 0) {
                    LegacyIOSWebSelectionRect *last = [selectionRects lastObject];
                    endEdge = LIBSelectionEdgeRect(last, NO);
                    if (documentView != nil) {
                        endEdge = [documentView convertRect:endEdge toView:nil];
                    }
                    endIsHorizontal = [last isHorizontal];
                }
            } else {
                caretRect = [frame caretRect];
                if (documentView != nil) {
                    caretRect = [documentView convertRect:caretRect toView:nil];
                }
                if (state == 1 && editableFocused) {
                    hasEditableSelection = [frame hasEditableSelection];
                } else {
                    hasEditableSelection = NO;
                }
            }
        }
        NSDictionary *result = [[NSDictionary alloc] initWithObjectsAndKeys:
            [NSNumber numberWithUnsignedInteger:generation], @"generation",
            [NSNumber numberWithBool:frameAvailable], @"frameAvailable",
            [NSNumber numberWithInteger:state], @"state",
            rects, @"rects",
            [NSNumber numberWithUnsignedInteger:engineRectCount], @"engineRectCount",
            [NSValue valueWithCGRect:boundingRect], @"boundingRect",
            [NSValue valueWithCGRect:startEdge], @"startEdge",
            [NSValue valueWithCGRect:endEdge], @"endEdge",
            [NSValue valueWithCGRect:caretRect], @"caretRect",
            [NSNumber numberWithBool:startIsHorizontal], @"startIsHorizontal",
            [NSNumber numberWithBool:endIsHorizontal], @"endIsHorizontal",
            [NSNumber numberWithBool:hasEditableSelection], @"hasEditableSelection",
            nil];
        [self performSelectorOnMainThread:@selector(applyCaretRefreshResultOnMainThread:) withObject:result waitUntilDone:NO];
        [result release];
    });
}

- (void)applyCaretRefreshResultOnMainThread:(id)result
{
    unsigned int generation = [[result objectForKey:@"generation"] unsignedIntegerValue];
    if (_invalidated || generation != _refreshGeneration) {
        return;
    }
    int previousState = _selectionState;
    BOOL frameAvailable = [[result objectForKey:@"frameAvailable"] boolValue];
    int state = frameAvailable ? [[result objectForKey:@"state"] integerValue] : 0;
    _selectionState = state;
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, @"caret-refresh", 8,
            @"previousState=%@ state=%@ editableFocused=%d visible=(%.2f,%.2f %.2fx%.2f) dragging=%d menuAfterRefresh=%d async=1 uiBlocked=0",
            LIBSelectionStateName(previousState), LIBSelectionStateName(state), (int)_editableElementFocused,
            _visibleDocumentRect.origin.x, _visibleDocumentRect.origin.y,
            _visibleDocumentRect.size.width, _visibleDocumentRect.size.height,
            (int)_draggingSelection, (int)_showMenuAfterRefresh);
    }
    if (!frameAvailable) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"caret-refresh-abort", 64,
                @"reason=no-selected-or-main-frame previousState=%@ async=1",
                LIBSelectionStateName(previousState));
        }
        [self hideCaret];
        [self hideSelectionChrome];
        [self hideSelectionMenu];
    } else if (state == 2) {
        NSArray *engineRects = [result objectForKey:@"rects"];
        CGRect boundingRect = [[result objectForKey:@"boundingRect"] CGRectValue];
        CGRect startEdge = [[result objectForKey:@"startEdge"] CGRectValue];
        CGRect endEdge = [[result objectForKey:@"endEdge"] CGRectValue];
        BOOL startIsHorizontal = [[result objectForKey:@"startIsHorizontal"] boolValue];
        BOOL endIsHorizontal = [[result objectForKey:@"endIsHorizontal"] boolValue];
        NSUInteger previousPool = [_selectionLayers count];
        [self hideCaret];
        while ([engineRects count] > [_selectionLayers count]) {
            CALayer *layer = [CALayer layer];
            [layer setBackgroundColor:[[UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:0.28] CGColor]];
            [_selectionLayers addObject:layer];
            [[_documentHostView layer] addSublayer:layer];
        }
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        NSUInteger index = 0;
        for (NSValue *value in engineRects) {
            CALayer *layer = [_selectionLayers objectAtIndex:index];
            [layer setFrame:[value CGRectValue]];
            [layer setHidden:NO];
            index = index + 1;
        }
        while (index < [_selectionLayers count]) {
            CALayer *layer = [_selectionLayers objectAtIndex:index];
            [layer setHidden:YES];
            index = index + 1;
        }
        NSUInteger keepLimit = [_selectionLayers count];
        if (keepLimit > 24) {
            keepLimit = 24;
        }
        if ([engineRects count] > keepLimit) {
            keepLimit = [engineRects count];
        }
        while ([_selectionLayers count] > keepLimit) {
            CALayer *layer = [_selectionLayers lastObject];
            [layer removeFromSuperlayer];
            [_selectionLayers removeLastObject];
        }
        _selectionBoundingRect = boundingRect;
        if (!CGRectIsNull(startEdge) && !CGRectIsNull(endEdge)) {
            [_startHandleView setEdgeRectInDocument:startEdge horizontalText:startIsHorizontal];
            [_endHandleView setEdgeRectInDocument:endEdge horizontalText:endIsHorizontal];
            [_startHandleView setHidden:NO];
            [_endHandleView setHidden:NO];
        } else {
            [_startHandleView setHidden:YES];
            [_endHandleView setHidden:YES];
        }
        [CATransaction commit];
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            BOOL handlesVisible = ![_startHandleView isHidden] && ![_endHandleView isHidden];
            LIBDiagnosticLogRateLimitedInternal(4, @"selection-geometry", 4,
                @"engineRects=%lu visibleLayers=%lu previousPool=%lu retainedPool=%lu bounding=(%.2f,%.2f %.2fx%.2f) startValid=%d start=(%.2f,%.2f %.2fx%.2f) startHorizontal=%d endValid=%d end=(%.2f,%.2f %.2fx%.2f) endHorizontal=%d handlesVisible=%d async=1",
                (unsigned long)[[result objectForKey:@"engineRectCount"] unsignedIntegerValue],
                (unsigned long)[engineRects count], (unsigned long)previousPool,
                (unsigned long)[_selectionLayers count],
                boundingRect.origin.x, boundingRect.origin.y, boundingRect.size.width, boundingRect.size.height,
                (int)!CGRectIsNull(startEdge),
                startEdge.origin.x, startEdge.origin.y, startEdge.size.width, startEdge.size.height,
                (int)startIsHorizontal,
                (int)!CGRectIsNull(endEdge),
                endEdge.origin.x, endEdge.origin.y, endEdge.size.width, endEdge.size.height,
                (int)endIsHorizontal, (int)handlesVisible);
        }
        [self ensureCaretLayerIsFrontmost];
    } else {
        [self hideSelectionChrome];
        CGRect caretRect = [[result objectForKey:@"caretRect"] CGRectValue];
        _selectionBoundingRect = caretRect;
        BOOL hasEditableSelection = [[result objectForKey:@"hasEditableSelection"] boolValue];
        if (state == 1 && _editableElementFocused && hasEditableSelection && !CGRectIsNull(caretRect) && !CGRectIsInfinite(caretRect) && CGRectGetHeight(caretRect) > 0.0) {
            UIScreen *screen = [UIScreen mainScreen];
            CGFloat scale = 1.0;
            if ([screen respondsToSelector:@selector(scale)]) {
                scale = [screen scale];
            }
            CGFloat clampedScale = scale <= 1.0 ? 1.0 : scale;
            CGFloat minimumWidth = 2.0 / clampedScale;
            CGFloat x = floorf(caretRect.origin.x * scale) / scale;
            CGFloat y = floorf(caretRect.origin.y * scale) / scale;
            CGFloat width = caretRect.size.width;
            if (minimumWidth > width) {
                width = minimumWidth;
            }
            CGFloat height = ceilf(caretRect.size.height * scale) / scale;
            caretRect = CGRectMake(x, y, width, height);
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            [self ensureCaretLayerIsFrontmost];
            [_caretLayer setFrame:caretRect];
            [_caretLayer setHidden:NO];
            [_caretLayer setOpacity:1.0];
            [CATransaction commit];
            if ([LIBDiagnostics isCategoryEnabled:4]) {
                LIBDiagnosticLogRateLimitedInternal(4, @"caret-visible", 8,
                    @"rect=(%.2f,%.2f %.2fx%.2f) scale=%.2f editableFocused=%d editableSelection=%d async=1",
                    caretRect.origin.x, caretRect.origin.y, caretRect.size.width, caretRect.size.height,
                    scale, (int)_editableElementFocused, (int)hasEditableSelection);
            }
            [self resetCaretBlink];
        } else {
            if ([LIBDiagnostics isCategoryEnabled:4]) {
                LIBDiagnosticLogRateLimitedInternal(4, @"caret-hidden", 8,
                    @"state=%@ editableFocused=%d editableSelection=%d rectNull=%d rectInfinite=%d rect=(%.2f,%.2f %.2fx%.2f) async=1",
                    LIBSelectionStateName(state), (int)_editableElementFocused, (int)hasEditableSelection,
                    (int)CGRectIsNull(caretRect), (int)CGRectIsInfinite(caretRect),
                    caretRect.origin.x, caretRect.origin.y, caretRect.size.width, caretRect.size.height);
            }
            [self hideCaret];
            if (state == 0) {
                [self hideSelectionMenu];
            }
        }
    }
    if (!_showMenuAfterRefresh) {
        if ([[UIMenuController sharedMenuController] isMenuVisible]) {
            [self positionSelectionMenuAnimated:NO];
        }
    } else {
        _showMenuAfterRefresh = NO;
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"menu-after-refresh", 256,
                @"action=position animated=1 state=%@", LIBSelectionStateName(_selectionState));
        }
        [self positionSelectionMenuAnimated:YES];
    }
    BOOL refreshAgain = _refreshAgain;
    _refreshAgain = NO;
    _refreshScheduled = NO;
    if (refreshAgain) {
        [self scheduleCaretRefresh];
    }
}

- (void)resetCaretBlink
{
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, @"caret-blink-reset", 32,
            @"frame=(%.2f,%.2f %.2fx%.2f) hidden=%d",
            [_caretLayer frame].origin.x, [_caretLayer frame].origin.y,
            [_caretLayer frame].size.width, [_caretLayer frame].size.height,
            (int)[_caretLayer isHidden]);
    }
    [_caretLayer removeAnimationForKey:@"LIBCaretBlink"];
    [_caretLayer setOpacity:1.0];
    CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"opacity"];
    [animation setFromValue:[NSNumber numberWithFloat:1.0]];
    [animation setToValue:[NSNumber numberWithFloat:0.0]];
    [animation setDuration:0.5];
    [animation setAutoreverses:YES];
    [animation setRepeatCount:INFINITY];
    [animation setBeginTime:CACurrentMediaTime() + 0.5];
    [_caretLayer addAnimation:animation forKey:@"LIBCaretBlink"];
}

- (void)hideCaret
{
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, @"caret-hide", 32,
            @"wasHidden=%d frame=(%.2f,%.2f %.2fx%.2f)",
            (int)[_caretLayer isHidden],
            [_caretLayer frame].origin.x, [_caretLayer frame].origin.y,
            [_caretLayer frame].size.width, [_caretLayer frame].size.height);
    }
    [_caretLayer removeAnimationForKey:@"LIBCaretBlink"];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [_caretLayer setHidden:YES];
    [_caretLayer setOpacity:1.0];
    [CATransaction commit];
}

- (void)hideSelectionChrome
{
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, @"selection-chrome-hide", 32,
            @"state=%@ layerPool=%lu startHidden=%d endHidden=%d",
            LIBSelectionStateName(_selectionState), (unsigned long)[_selectionLayers count],
            (int)[_startHandleView isHidden], (int)[_endHandleView isHidden]);
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (CALayer *layer in _selectionLayers) {
        [layer setHidden:YES];
    }
    [_startHandleView setHidden:YES];
    [_endHandleView setHidden:YES];
    [CATransaction commit];
    if (_selectionState != 2) {
        _selectionBoundingRect = CGRectNull;
    }
}

- (void)didCompleteTapAtDocumentPoint:(CGPoint)point
{
    if (_invalidated || _webView == nil) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"tap-selection-rejected", 64,
                @"point=(%.2f,%.2f) invalidated=%d webView=%p",
                point.x, point.y, (int)_invalidated, _webView);
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogBoundedInternal(4, @"tap-selection", 256,
            @"point=(%.2f,%.2f) previousState=%@ editableFocused=%d",
            point.x, point.y, LIBSelectionStateName(_selectionState), (int)_editableElementFocused);
    }
    [self hideSelectionMenu];
    LIBRunTextInteractionOnWebThread(self, ^{
        if (_invalidated || _webView == nil) {
            return;
        }
        LegacyIOSWebFrame *frame = [(LegacyIOSWebFrameView *)[_webView _frameViewAtWindowPoint:point] webFrame];
        BOOL editableSelection = [frame hasEditableSelection];
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"tap-selection-engine", 256,
                @"point=(%.2f,%.2f) frame=%p editableSelection=%d moveCaret=%d",
                point.x, point.y, frame, (int)editableSelection, (int)editableSelection);
        }
        if (editableSelection) {
            [frame moveSelectionToPoint:point];
        }
        [self performSelectorOnMainThread:@selector(scheduleCaretRefresh) withObject:nil waitUntilDone:NO];
    });
}

- (void)handleLongPress:(id)gestureRecognizer
{
    UILongPressGestureRecognizer *recognizer = (UILongPressGestureRecognizer *)gestureRecognizer;
    if ([recognizer state] == UIGestureRecognizerStateBegan && !_invalidated && _webView != nil) {
        CGPoint point = [recognizer locationInView:_documentHostView];
        CGPoint anchorPoint = [recognizer locationInView:_menuResponder];
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"long-press", 256,
                @"gestureState=began point=(%.2f,%.2f) selectionState=%@",
                point.x, point.y, LIBSelectionStateName(_selectionState));
        }
        LIBRunTextInteractionOnWebThread(self, ^{
            if (_invalidated || _webView == nil) {
                return;
            }
            LegacyIOSWebFrame *frame = [(LegacyIOSWebFrameView *)[_webView _frameViewAtWindowPoint:point] webFrame];
            if (frame == nil) {
                if ([LIBDiagnostics isCategoryEnabled:4]) {
                    LIBDiagnosticLogBoundedInternal(4, @"long-press-rejected", 64,
                        @"point=(%.2f,%.2f) reason=no-frame async=1", point.x, point.y);
                }
                return;
            }
            id element = [frame elementAtPoint:point];
            id linkURL = [element objectForKey:@"WebElementLinkURL"];
            id imageURL = [element objectForKey:@"WebElementImageURL"];
            if (linkURL == nil && imageURL == nil) {
                [frame moveSelectionToPoint:point];
                [frame aggressivelyExpandSelectionToWordContainingCaretSelection];
                if ([LIBDiagnostics isCategoryEnabled:4]) {
                    LIBDiagnosticLogBoundedInternal(4, @"long-press-select", 128,
                        @"point=(%.2f,%.2f) moveCaret=1 expandWord=1 showMenuAfterRefresh=1 async=1 uiBlocked=0",
                        point.x, point.y);
                }
                [self performSelectorOnMainThread:@selector(showSelectionMenuAfterRefresh) withObject:nil waitUntilDone:NO];
            } else {
                NSMutableDictionary *info = [NSMutableDictionary dictionary];
                if (linkURL != nil) {
                    [info setObject:linkURL forKey:@"LinkURL"];
                }
                if (imageURL != nil) {
                    [info setObject:imageURL forKey:@"ImageURL"];
                }
                [info setObject:[NSValue valueWithCGPoint:anchorPoint] forKey:@"AnchorPoint"];
                if ([LIBDiagnostics isCategoryEnabled:4]) {
                    LIBDiagnosticLogBoundedInternal(4, @"long-press-element", 256,
                        @"point=(%.2f,%.2f) link=%d image=%d async=1 uiBlocked=0",
                        point.x, point.y, (int)(linkURL != nil), (int)(imageURL != nil));
                }
                [self performSelectorOnMainThread:@selector(presentElementActionMenuWithInfo:) withObject:info waitUntilDone:NO];
            }
        });
    } else {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"long-press", 256,
                @"gestureState=%@ invalidated=%d webView=%p selectionState=%@",
                LIBGestureStateName((int)[recognizer state]), (int)_invalidated, _webView,
                LIBSelectionStateName(_selectionState));
        }
    }
}

- (BOOL)gestureRecognizer:(id)gestureRecognizer shouldReceiveTouch:(id)touch
{
    if (gestureRecognizer != _longPressRecognizer) {
        return YES;
    }
    UIView *touchedView = [touch view];
    if (touchedView == _startHandleView || [touchedView isDescendantOfView:_startHandleView]) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"long-press-filter", 128,
                @"accept=0 reason=start-handle touchedView=%p", touchedView);
        }
        return NO;
    }
    if (touchedView == _endHandleView || [touchedView isDescendantOfView:_endHandleView]) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"long-press-filter", 128,
                @"accept=0 reason=end-handle touchedView=%p", touchedView);
        }
        return NO;
    }
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogBoundedInternal(4, @"long-press-filter", 128,
            @"accept=1 touchedView=%p", touchedView);
    }
    return YES;
}

- (void)presentElementActionMenuWithInfo:(id)info
{
    if (_invalidated) {
        return;
    }
    id linkURL = [info objectForKey:@"LinkURL"];
    id imageURL = [info objectForKey:@"ImageURL"];
    if (linkURL == nil && imageURL == nil) {
        return;
    }
    CGPoint anchorPoint = [[info objectForKey:@"AnchorPoint"] CGPointValue];
    [self dismissElementActionSheet];
    [_elementLinkURL release];
    _elementLinkURL = [linkURL retain];
    [_elementImageURL release];
    _elementImageURL = [imageURL retain];
    NSString *title = linkURL != nil ? [linkURL absoluteString] : nil;
    UIActionSheet *actionSheet = [[UIActionSheet alloc] initWithTitle:title delegate:self cancelButtonTitle:nil destructiveButtonTitle:nil otherButtonTitles:nil];
    _elementOpenButtonIndex = -1;
    _elementOpenNewTabButtonIndex = -1;
    _elementCopyButtonIndex = -1;
    _elementSaveImageButtonIndex = -1;
    if (linkURL == nil) {
        _elementSaveImageButtonIndex = [actionSheet addButtonWithTitle:@"Save Image"];
        _elementCopyButtonIndex = [actionSheet addButtonWithTitle:@"Copy"];
    } else {
        _elementOpenButtonIndex = [actionSheet addButtonWithTitle:@"Open"];
        _elementOpenNewTabButtonIndex = [actionSheet addButtonWithTitle:@"Open in New Tab"];
        _elementCopyButtonIndex = [actionSheet addButtonWithTitle:@"Copy"];
    }
    NSInteger cancelButtonIndex = [actionSheet addButtonWithTitle:@"Cancel"];
    [actionSheet setCancelButtonIndex:cancelButtonIndex];
    _elementActionSheet = actionSheet;
    NSInteger idiom = 0;
    if ([[UIDevice currentDevice] respondsToSelector:@selector(userInterfaceIdiom)]) {
        idiom = [[UIDevice currentDevice] userInterfaceIdiom];
    }
    if (idiom == UIUserInterfaceIdiomPad) {
        [actionSheet showFromRect:CGRectMake(anchorPoint.x, anchorPoint.y, 1.0, 1.0) inView:_menuResponder animated:YES];
    } else {
        [actionSheet showInView:_menuResponder];
    }
}

- (void)dismissElementActionSheet
{
    [_elementActionSheet setDelegate:nil];
    [_elementActionSheet dismissWithClickedButtonIndex:[_elementActionSheet cancelButtonIndex] animated:NO];
    [_elementActionSheet release];
    _elementActionSheet = nil;
}

- (void)actionSheet:(id)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex{
    if (actionSheet != _elementActionSheet) {
        return;
    }
    NSURL *linkURL = [[_elementLinkURL retain] autorelease];
    NSURL *imageURL = [[_elementImageURL retain] autorelease];
    if (buttonIndex == _elementOpenButtonIndex && linkURL != nil) {
        LIBRunTextInteractionOnWebThread(self, ^{
            if (_invalidated || _webView == nil) {
                return;
            }
            LegacyIOSWebFrame *frame = [_webView _selectedOrMainFrame];
            [frame loadRequest:[NSURLRequest requestWithURL:linkURL]];
        });
    } else if (buttonIndex == _elementOpenNewTabButtonIndex && linkURL != nil) {
        if ([_menuResponder respondsToSelector:@selector(openLinkInNewTab:)]) {
            [(id<LIBTextInteractionMenuResponder>)_menuResponder openLinkInNewTab:linkURL];
        }
    } else if (buttonIndex == _elementCopyButtonIndex && linkURL != nil) {
        [[UIPasteboard generalPasteboard] setURL:linkURL];
    } else if (buttonIndex == _elementCopyButtonIndex && imageURL != nil) {
        [self beginImageFetch:imageURL forSaving:NO];
    } else if (buttonIndex == _elementSaveImageButtonIndex && imageURL != nil) {
        [self beginImageFetch:imageURL forSaving:YES];
    }
}

- (void)actionSheet:(id)actionSheet didDismissWithButtonIndex:(NSInteger)buttonIndex{
    if (actionSheet == _elementActionSheet) {
        [_elementActionSheet setDelegate:nil];
        [_elementActionSheet release];
        _elementActionSheet = nil;
    }
}

- (void)beginImageFetch:(id)url forSaving:(BOOL)saving
{
    [self cancelImageFetch];
    _elementImageFetchIsForSaving = saving;
    _elementImageFetchData = [[NSMutableData alloc] init];
    NSURLRequest *request = [NSURLRequest requestWithURL:url cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:30.0];
    _elementImageFetchConnection = [[NSURLConnection alloc] initWithRequest:request delegate:self startImmediately:YES];
}

- (void)cancelImageFetch
{
    [_elementImageFetchConnection cancel];
    [_elementImageFetchConnection release];
    _elementImageFetchConnection = nil;
    [_elementImageFetchData release];
    _elementImageFetchData = nil;
}

- (void)connection:(id)connection didReceiveData:(id)data
{
    if (connection == _elementImageFetchConnection) {
        [_elementImageFetchData appendData:data];
    }
}

- (void)connection:(id)connection didFailWithError:(id)error
{
    if (connection == _elementImageFetchConnection) {
        [self cancelImageFetch];
    }
}

- (void)connectionDidFinishLoading:(id)connection
{
    if (connection == _elementImageFetchConnection) {
        UIImage *image = [[UIImage alloc] initWithData:_elementImageFetchData];
        [self finishImageFetchWithImage:image];
        [image release];
        [_elementImageFetchConnection release];
        _elementImageFetchConnection = nil;
        [_elementImageFetchData release];
        _elementImageFetchData = nil;
    }
}

- (void)finishImageFetchWithImage:(id)image
{
    if (image == nil) {
        return;
    }
    if (!_elementImageFetchIsForSaving) {
        [[UIPasteboard generalPasteboard] setImage:image];
    } else {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil);
    }
}

- (void)finishSelectionDragShowingMenu:(BOOL)showMenu
{
    if (!_draggingSelection) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogRateLimitedInternal(4, @"selection-drag-finish-skip", 16,
                @"showMenu=%d reason=not-dragging", (int)showMenu);
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        BOOL restoreScroll = NO;
        if (_containingScrollView != nil) {
            restoreScroll = _scrollViewWasEnabled;
        }
        LIBDiagnosticLogBoundedInternal(4, @"selection-drag-finish", 256,
            @"showMenu=%d baseIsStart=%d restoreScroll=%d visible=(%.2f,%.2f %.2fx%.2f)",
            (int)showMenu, (int)_dragBaseIsStart, (int)restoreScroll,
            _visibleDocumentRect.origin.x, _visibleDocumentRect.origin.y,
            _visibleDocumentRect.size.width, _visibleDocumentRect.size.height);
    }
    _draggingSelection = NO;
    if (_containingScrollView != nil && _scrollViewWasEnabled) {
        [_containingScrollView setScrollEnabled:YES];
    }
    _scrollViewWasEnabled = NO;
    if (showMenu) {
        _showMenuAfterRefresh = YES;
    }
    [self scheduleCaretRefresh];
}

- (void)handleSelectionPan:(id)gestureRecognizer
{
    UIPanGestureRecognizer *recognizer = (UIPanGestureRecognizer *)gestureRecognizer;
    if (_invalidated || _webView == nil) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"selection-drag-rejected", 64,
                @"gestureState=%@ invalidated=%d webView=%p",
                LIBGestureStateName((int)[recognizer state]), (int)_invalidated, _webView);
        }
        return;
    }
    LIBSelectionHandleView *handle = (LIBSelectionHandleView *)[recognizer view];
    CGPoint location = [recognizer locationInView:_documentHostView];
    UIGestureRecognizerState gestureState = [recognizer state];
    if (gestureState == UIGestureRecognizerStateChanged) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogRateLimitedInternal(4, @"selection-drag-change", 6,
                @"handle=%@ location=(%.2f,%.2f) dragging=%d baseIsStart=%d touchOffset=(%.2f,%.2f)",
                [handle representsStart] ? @"start" : @"end", location.x, location.y,
                (int)_draggingSelection, (int)_dragBaseIsStart, _dragTouchOffset.x, _dragTouchOffset.y);
        }
    } else {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"selection-drag-state", 256,
                @"gestureState=%@ handle=%@ location=(%.2f,%.2f) dragging=%d",
                LIBGestureStateName((int)gestureState), [handle representsStart] ? @"start" : @"end",
                location.x, location.y, (int)_draggingSelection);
        }
    }
    if (_selectionState == 2) {
        if (gestureState == UIGestureRecognizerStateBegan) {
            [self hideSelectionMenu];
            _draggingSelection = YES;
            _scrollViewWasEnabled = [_containingScrollView isScrollEnabled];
            if (_scrollViewWasEnabled) {
                [_containingScrollView setScrollEnabled:NO];
            }
            CGPoint anchor = [handle anchorPointInView:_documentHostView];
            _dragTouchOffset = CGPointMake(location.x - anchor.x, location.y - anchor.y);
            _dragBaseIsStart = ![handle representsStart];
            BOOL baseIsStart = _dragBaseIsStart;
            LIBRunTextInteractionOnWebThread(self, ^{
                if (_invalidated || _webView == nil) {
                    return;
                }
                LegacyIOSWebFrame *frame = [_webView _selectedOrMainFrame];
                if (frame == nil || [frame selectionState] != 2) {
                    return;
                }
                if (baseIsStart) {
                    [frame setRangedSelectionBaseToCurrentSelectionStart];
                } else {
                    [frame setRangedSelectionBaseToCurrentSelectionEnd];
                }
            });
            if ([LIBDiagnostics isCategoryEnabled:4]) {
                BOOL disabledScroll = NO;
                if (_containingScrollView != nil) {
                    disabledScroll = _scrollViewWasEnabled;
                }
                LIBDiagnosticLogBoundedInternal(4, @"selection-drag-begin", 128,
                    @"handle=%@ location=(%.2f,%.2f) anchor=(%.2f,%.2f) touchOffset=(%.2f,%.2f) baseIsStart=%d disabledScroll=%d async=1 uiBlocked=0",
                    [handle representsStart] ? @"start" : @"end", location.x, location.y,
                    anchor.x, anchor.y, _dragTouchOffset.x, _dragTouchOffset.y,
                    (int)_dragBaseIsStart, (int)disabledScroll);
            }
        } else if (gestureState == UIGestureRecognizerStateChanged) {
            if (_draggingSelection) {
                CGPoint extent = CGPointMake(location.x - _dragTouchOffset.x, location.y - _dragTouchOffset.y);
                BOOL baseIsStart = _dragBaseIsStart;
                LIBRunTextInteractionOnWebThread(self, ^{
                    if (_invalidated || _webView == nil) {
                        return;
                    }
                    LegacyIOSWebFrame *frame = [_webView _selectedOrMainFrame];
                    if (frame == nil || [frame selectionState] != 2) {
                        return;
                    }
                    BOOL selectionChanged = [frame setRangedSelectionExtentPoint:extent baseIsStart:baseIsStart allowFlipping:NO];
                    if ([LIBDiagnostics isCategoryEnabled:4]) {
                        LIBDiagnosticLogRateLimitedInternal(4, @"selection-drag-extent", 6,
                            @"extent=(%.2f,%.2f) baseIsStart=%d allowFlipping=0 selectionChanged=%d async=1 uiBlocked=0",
                            extent.x, extent.y, (int)baseIsStart, (int)selectionChanged);
                    }
                    [self performSelectorOnMainThread:@selector(scheduleCaretRefresh) withObject:nil waitUntilDone:NO];
                });
            }
        } else if (gestureState == UIGestureRecognizerStateEnded || gestureState == UIGestureRecognizerStateCancelled || gestureState == UIGestureRecognizerStateFailed) {
            [self finishSelectionDragShowingMenu:YES];
        }
    } else {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"selection-drag-rejected", 128,
                @"gestureState=%@ cachedState=%@ reason=no-ranged-selection uiBlocked=0",
                LIBGestureStateName((int)gestureState), LIBSelectionStateName(_selectionState));
        }
        if (gestureState == UIGestureRecognizerStateEnded || gestureState == UIGestureRecognizerStateCancelled || gestureState == UIGestureRecognizerStateFailed) {
            [self finishSelectionDragShowingMenu:NO];
        }
    }
}

- (BOOL)canPerformMenuAction:(SEL)action
{
    BOOL allowed = NO;
    if (!_invalidated) {
        if (action == @selector(copy:)) {
            allowed = _selectionState == 2;
        } else if (action == @selector(select:)) {
            allowed = _selectionState == 1;
        } else if (action == @selector(selectAll:)) {
            allowed = _selectionState != 0;
        }
    }
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, @"menu-action-query", 16,
            @"action=%@ state=%@ invalidated=%d allowed=%d",
            NSStringFromSelector(action), LIBSelectionStateName(_selectionState),
            (int)_invalidated, (int)allowed);
    }
    return allowed;
}

- (void)copySelection:(id)sender
{
    [self hideSelectionMenu];
    LIBRunTextInteractionOnWebThread(self, ^{
        if (_invalidated || _webView == nil) {
            return;
        }
        LegacyIOSWebFrame *frame = [_webView _selectedOrMainFrame];
        NSString *selectedString = [[frame _selectedString] copy];
        [self performSelectorOnMainThread:@selector(copySelectedStringToPasteboardOnMainThread:) withObject:selectedString waitUntilDone:NO];
        [selectedString release];
    });
}

- (void)copySelectedStringToPasteboardOnMainThread:(id)string
{
    NSUInteger length = [string length];
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogBoundedInternal(4, @"menu-copy", 128,
            @"state=%@ selectedLength=%lu copied=%d async=1 uiBlocked=0",
            LIBSelectionStateName(_selectionState), (unsigned long)length, (int)(length != 0));
    }
    if (length != 0) {
        [[UIPasteboard generalPasteboard] setString:string];
    }
}

- (void)selectWord:(id)sender
{
    LIBRunTextInteractionOnWebThread(self, ^{
        if (_invalidated || _webView == nil) {
            return;
        }
        LegacyIOSWebFrame *frame = [_webView _selectedOrMainFrame];
        int state = [frame selectionState];
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"menu-select-word", 128,
                @"frame=%p state=%@ expand=%d async=1 uiBlocked=0",
                frame, LIBSelectionStateName(state), (int)(state == 1));
        }
        if (state == 1) {
            [frame aggressivelyExpandSelectionToWordContainingCaretSelection];
        }
        [self performSelectorOnMainThread:@selector(showSelectionMenuAfterRefresh) withObject:nil waitUntilDone:NO];
    });
}

- (void)selectAllText:(id)sender
{
    LIBRunTextInteractionOnWebThread(self, ^{
        if (_invalidated || _webView == nil) {
            return;
        }
        LegacyIOSWebFrame *frame = [_webView _selectedOrMainFrame];
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"menu-select-all", 128,
                @"frame=%p async=1 uiBlocked=0", frame);
        }
        [frame _selectAll];
        [self performSelectorOnMainThread:@selector(showSelectionMenuAfterRefresh) withObject:nil waitUntilDone:NO];
    });
}

- (void)showSelectionMenuAfterRefresh
{
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogBoundedInternal(4, @"menu-schedule", 256,
            @"state=%@ bounding=(%.2f,%.2f %.2fx%.2f)",
            LIBSelectionStateName(_selectionState),
            _selectionBoundingRect.origin.x, _selectionBoundingRect.origin.y,
            _selectionBoundingRect.size.width, _selectionBoundingRect.size.height);
    }
    _showMenuAfterRefresh = YES;
    [self scheduleCaretRefresh];
}

- (void)positionSelectionMenuAnimated:(BOOL)animated
{
    if (_invalidated || CGRectIsNull(_selectionBoundingRect) || CGRectIsEmpty(_selectionBoundingRect)) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"menu-position-rejected", 128,
                @"invalidated=%d boundingNull=%d boundingEmpty=%d state=%@",
                (int)_invalidated, (int)CGRectIsNull(_selectionBoundingRect),
                (int)CGRectIsEmpty(_selectionBoundingRect), LIBSelectionStateName(_selectionState));
        }
        return;
    }
    UIView *responder = nil;
    if (!_editableElementFocused) {
        if (![_endHandleView isHidden]) {
            responder = _endHandleView;
        } else {
            responder = _startHandleView;
        }
    } else {
        responder = _menuResponder;
    }
    BOOL alreadyFirstResponder = [responder isFirstResponder];
    BOOL becameResponder = YES;
    if (!alreadyFirstResponder) {
        becameResponder = [responder becomeFirstResponder];
    }
    if (!becameResponder) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"menu-position-rejected", 128,
                @"reason=responder-failed responder=%p state=%@ editableFocused=%d",
                responder, LIBSelectionStateName(_selectionState), (int)_editableElementFocused);
        }
        return;
    }
    CGRect visibleRect = _visibleDocumentRect;
    if (CGRectIsNull(visibleRect) || CGRectIsEmpty(visibleRect)) {
        visibleRect = [_documentHostView bounds];
    }
    CGRect targetRect = CGRectIntersection(_selectionBoundingRect, visibleRect);
    if (CGRectIsNull(targetRect) || CGRectIsEmpty(targetRect)) {
        CGFloat midX = CGRectGetMidX(_selectionBoundingRect);
        CGFloat minX = CGRectGetMinX(visibleRect);
        CGFloat x = midX > minX ? midX : minX;
        CGFloat maxX = CGRectGetMaxX(visibleRect);
        if (maxX < x) {
            x = maxX;
        }
        CGFloat midY = CGRectGetMidY(_selectionBoundingRect);
        CGFloat minY = CGRectGetMinY(visibleRect);
        CGFloat y = midY > minY ? midY : minY;
        CGFloat maxY = CGRectGetMaxY(visibleRect);
        if (maxY < y) {
            y = maxY;
        }
        targetRect = CGRectMake(x, y, 1.0, 1.0);
    }
    UIMenuController *menuController = [UIMenuController sharedMenuController];
    BOOL menuVisible = [menuController isMenuVisible];
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogBoundedInternal(4, @"menu-position", 256,
            @"animated=%d update=%d responder=%p alreadyFirstResponder=%d bounding=(%.2f,%.2f %.2fx%.2f) visible=(%.2f,%.2f %.2fx%.2f) target=(%.2f,%.2f %.2fx%.2f)",
            (int)animated, (int)menuVisible, responder, (int)alreadyFirstResponder,
            _selectionBoundingRect.origin.x, _selectionBoundingRect.origin.y,
            _selectionBoundingRect.size.width, _selectionBoundingRect.size.height,
            visibleRect.origin.x, visibleRect.origin.y, visibleRect.size.width, visibleRect.size.height,
            targetRect.origin.x, targetRect.origin.y, targetRect.size.width, targetRect.size.height);
    }
    if (!menuVisible && NSClassFromString(@"UIEditMenuInteraction") != nil) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"menu-position-rejected", 128,
                @"reason=modern-edit-menu-interaction-unsupported");
        }
    } else {
        [menuController setTargetRect:targetRect inView:_documentHostView];
        if (!menuVisible) {
            [menuController setMenuVisible:YES animated:animated];
        } else {
            [menuController update];
        }
    }
}

- (void)hideSelectionMenu
{
    _showMenuAfterRefresh = NO;
    UIMenuController *menuController = [UIMenuController sharedMenuController];
    BOOL menuVisible = [menuController isMenuVisible];
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogBoundedInternal(4, @"menu-hide", 256,
            @"wasVisible=%d startFirstResponder=%d endFirstResponder=%d state=%@",
            (int)menuVisible, (int)[_startHandleView isFirstResponder],
            (int)[_endHandleView isFirstResponder], LIBSelectionStateName(_selectionState));
    }
    if (menuVisible) {
        [menuController setMenuVisible:NO animated:NO];
    }
    if ([_startHandleView isFirstResponder]) {
        [_startHandleView resignFirstResponder];
    }
    if ([_endHandleView isFirstResponder]) {
        [_endHandleView resignFirstResponder];
    }
}

- (void)editableElementFocusDidChange:(BOOL)focused
{
    BOOL previous = _editableElementFocused;
    _editableElementFocused = focused;
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogBoundedInternal(4, @"editable-focus", 256,
            @"previous=%d focused=%d state=%@ caretHidden=%d",
            (int)previous, (int)focused, LIBSelectionStateName(_selectionState),
            (int)[_caretLayer isHidden]);
    }
    if (!focused) {
        [self hideCaret];
        [self scheduleCaretRefresh];
    } else {
        [self scheduleCaretRefresh];
    }
}

- (void)navigationDidStart
{
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogBoundedInternal(4, @"navigation-reset", 128,
            @"previousState=%@ dragging=%d refreshScheduled=%d menuVisible=%d layerPool=%lu",
            LIBSelectionStateName(_selectionState), (int)_draggingSelection, (int)_refreshScheduled,
            (int)[[UIMenuController sharedMenuController] isMenuVisible],
            (unsigned long)[_selectionLayers count]);
    }
    [self finishSelectionDragShowingMenu:NO];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(refreshCaret) object:nil];
    _refreshGeneration = _refreshGeneration + 1;
    _refreshScheduled = NO;
    _refreshAgain = NO;
    _selectionState = 0;
    [self hideSelectionMenu];
    [self hideCaret];
    [self hideSelectionChrome];
}

- (void)documentGeometryDidChange
{
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, @"document-geometry-change", 16,
            @"state=%@ visible=(%.2f,%.2f %.2fx%.2f) refreshScheduled=%d",
            LIBSelectionStateName(_selectionState),
            _visibleDocumentRect.origin.x, _visibleDocumentRect.origin.y,
            _visibleDocumentRect.size.width, _visibleDocumentRect.size.height,
            (int)_refreshScheduled);
    }
    if ([self hasActiveTextInteraction]) {
        [self scheduleCaretRefresh];
    }
}

- (void)documentDidScrollToVisibleRect:(CGRect)visibleRect
{
    CGRect previous = _visibleDocumentRect;
    _visibleDocumentRect = visibleRect;
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, @"document-scroll", 12,
            @"previous=(%.2f,%.2f %.2fx%.2f) visible=(%.2f,%.2f %.2fx%.2f) state=%@",
            previous.origin.x, previous.origin.y, previous.size.width, previous.size.height,
            visibleRect.origin.x, visibleRect.origin.y, visibleRect.size.width, visibleRect.size.height,
            LIBSelectionStateName(_selectionState));
    }
    if ([self hasActiveTextInteraction]) {
        [self ensureCaretLayerIsFrontmost];
        [self scheduleCaretRefresh];
    }
}

- (void)ensureCaretLayerIsFrontmost
{
    if (_invalidated || _documentHostView == nil || _caretLayer == nil) {
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, @"selection-chrome-frontmost", 32,
            @"layerPool=%lu caretHidden=%d startHidden=%d endHidden=%d",
            (unsigned long)[_selectionLayers count], (int)[_caretLayer isHidden],
            (int)[_startHandleView isHidden], (int)[_endHandleView isHidden]);
    }
    for (CALayer *layer in _selectionLayers) {
        [[_documentHostView layer] addSublayer:layer];
    }
    [[_documentHostView layer] addSublayer:_caretLayer];
    [_documentHostView bringSubviewToFront:_startHandleView];
    [_documentHostView bringSubviewToFront:_endHandleView];
}

- (void)invalidate
{
    if (_invalidated) {
        if ([LIBDiagnostics isCategoryEnabled:4]) {
            LIBDiagnosticLogBoundedInternal(4, @"controller-invalidate-skip", 16,
                @"controller=%p reason=already-invalidated", self);
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogBoundedInternal(4, @"controller-invalidate", 16,
            @"controller=%p state=%@ dragging=%d refreshScheduled=%d layerPool=%lu",
            self, LIBSelectionStateName(_selectionState), (int)_draggingSelection,
            (int)_refreshScheduled, (unsigned long)[_selectionLayers count]);
    }
    [self finishSelectionDragShowingMenu:NO];
    _invalidated = YES;
    [NSObject cancelPreviousPerformRequestsWithTarget:self];
    _refreshGeneration = _refreshGeneration + 1;
    _refreshScheduled = NO;
    _refreshAgain = NO;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self hideSelectionMenu];
    [self hideCaret];
    [self hideSelectionChrome];
    [self dismissElementActionSheet];
    [self cancelImageFetch];
    [_elementLinkURL release];
    _elementLinkURL = nil;
    [_elementImageURL release];
    _elementImageURL = nil;
    [_documentHostView removeGestureRecognizer:_longPressRecognizer];
    [_caretLayer removeFromSuperlayer];
    for (CALayer *layer in _selectionLayers) {
        [layer removeFromSuperlayer];
    }
    [_startHandleView removeFromSuperview];
    [_endHandleView removeFromSuperview];
    _webView = nil;
    _documentHostView = nil;
    _menuResponder = nil;
}

- (void)dealloc
{
    [self invalidate];
    [_longPressRecognizer release];
    [_startHandleView release];
    [_endHandleView release];
    [_selectionLayers release];
    [_caretLayer release];
    [super dealloc];
}

@end
