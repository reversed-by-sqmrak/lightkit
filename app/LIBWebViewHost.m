// LIBWebViewHost.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wincompatible-property-type"

#import "LWKEngine.h"
#import "LWKPage.h"
#import "LWKPageDelegate.h"
#import "LWKPageAutomation.h"
#import "LIBWebViewHost.h"
#import "LIBDiagnostics.h"
#import "LWKRuntimeMetrics.h"
#import "LWKDeviceProfile.h"
#import "LWKConstrainedSitePolicy.h"
#import "LWKStartPageBuilder.h"
#import "LIBWAKDocumentHostView.h"
#import "LIBTextInteractionController.h"
#import "LegacyIOSWebKit.h"
#import <objc/runtime.h>
#import <objc/message.h>

#pragma clang diagnostic pop

/* the dom nodes handed to the keyboard delegates expose these; the port has separate
   html input and textarea classes, so an informal protocol keeps the calls typed */
@protocol LIBWebDOMNodeAccess <NSObject>
- (BOOL)isContentEditable;
- (NSString *)nodeName;
- (BOOL)disabled;
- (BOOL)readOnly;
- (NSString *)type;
- (BOOL)_isTextField;
@end

/* private uikit classes the port returns for nested overflow scrolling */
@protocol LIBNativeOverflowScrollViewAccess <NSObject>
- (id)node;
- (void)setNode:(id)node;
- (id)overflowContentView;
- (void)setOverflowContentView:(id)contentView;
- (void)prepareForRemoval;
- (void)setBeingRemoved:(BOOL)flag;
- (void)fixUpViewAfterInsertion;
- (void)_replaceLayer:(CALayer *)layer;
@end

@protocol LIBWebPolicyDecisionListenerAccess <NSObject>
- (void)use;
- (void)ignore;
- (void)download;
@end

/* private uikit hooks: the scroll view shadow and pan hysteresis selectors exist on
   the ios versions the reference binary ran on but are not public api */
@interface UIScrollView (LIBWebViewHostPrivate)
- (void)_setShowsBackgroundShadow:(BOOL)show;
@end

@interface UIGestureRecognizer (LIBWebViewHostPrivate)
- (void)_setHysteresis:(CGFloat)hysteresis;
@end

NSString *const LWKPageErrorDomain = @"org.webkit.LightKit.Page";

unsigned int LIBScrollInvariants = 0;
unsigned int LIBScrollInvariantZoomClamped = 0;
unsigned int LIBScrollInvariantTapErasedByScroll = 0;
unsigned int LIBScrollInvariantOverflowViewDetached = 0;
unsigned int LIBScrollInvariantOffsetClampLag = 0;
unsigned int LIBScrollInvariantTapErasedWhileScrollIdle = 0;
float LIBScrollInvariantWorstBounceOverscroll = 0.0f;
float LIBScrollInvariantWorstErasedTapTravel = 0.0f;

static unsigned int LIBScrollInvariantReportedTotal = 0;

static SEL LIBNativeOverflowScrollViewInitializerSelector = 0;
static char LIBNativeOverflowScrollViewInitializerResolved = 0;
static Class LIBNativeOverflowScrollViewClassValue = Nil;
static Class LIBNativeOverflowContentViewClassValue = Nil;
static char LIBNativeOverflowScrollingAvailabilityReported = 0;

unsigned long long LIBCurrentResidentMemorySize(void)
{
    return LWKRuntimeResidentMemoryBytes();
}

void LIBRunOnRepositoryWebThread(id host, void (^block)(void))
{
    [host retain];
    WebThreadRun(^{
        block();
        dispatch_async(dispatch_get_main_queue(), ^{
            [host release];
        });
    });
}

void LIBLockRepositoryWebThread(void)
{
    WebThreadLock();
}

Class LIBNativeOverflowScrollViewClass(void)
{
    if (LIBNativeOverflowScrollViewClassValue == Nil) {
        LIBNativeOverflowScrollViewClassValue = NSClassFromString(@"UIWebOverflowScrollView");
    }
    return LIBNativeOverflowScrollViewClassValue;
}

Class LIBNativeOverflowContentViewClass(void)
{
    if (LIBNativeOverflowContentViewClassValue == Nil) {
        LIBNativeOverflowContentViewClassValue = NSClassFromString(@"UIWebOverflowContentView");
    }
    return LIBNativeOverflowContentViewClassValue;
}

SEL LIBNativeOverflowScrollViewInitializer(void)
{
    if (!LIBNativeOverflowScrollViewInitializerResolved) {
        LIBNativeOverflowScrollViewInitializerResolved = 1;
        Class scrollClass = LIBNativeOverflowScrollViewClass();
        if (scrollClass != Nil) {
            if ([scrollClass instancesRespondToSelector:@selector(initWithLayer:node:webBrowserView:)]) {
                LIBNativeOverflowScrollViewInitializerSelector = @selector(initWithLayer:node:webBrowserView:);
            } else if ([scrollClass instancesRespondToSelector:@selector(initWithLayer:node:webDocumentView:)]) {
                LIBNativeOverflowScrollViewInitializerSelector = @selector(initWithLayer:node:webDocumentView:);
            }
        }
    }
    return LIBNativeOverflowScrollViewInitializerSelector;
}

void LIBSetNativeOverflowHostView(id view, id host)
{
    if ([view respondsToSelector:@selector(setWebBrowserView:)]) {
        [view performSelector:@selector(setWebBrowserView:) withObject:host];
    } else if ([view respondsToSelector:@selector(setWebDocumentView:)]) {
        [view performSelector:@selector(setWebDocumentView:) withObject:host];
    }
}

BOOL LIBNativeOverflowScrollingIsAvailable(void)
{
    Class scrollClass = LIBNativeOverflowScrollViewClass();
    Class contentClass = LIBNativeOverflowContentViewClass();
    BOOL hasScrollClass = scrollClass != Nil;
    BOOL hasContentClass = contentClass != Nil;
    SEL initializer = LIBNativeOverflowScrollViewInitializer();
    BOOL hasInitializer = initializer != 0;
    BOOL hasFixUp = hasScrollClass && [scrollClass instancesRespondToSelector:@selector(fixUpViewAfterInsertion)];
    BOOL hasOverflowContentView = hasScrollClass && [scrollClass instancesRespondToSelector:@selector(setOverflowContentView:)];
    BOOL contentInitializer = hasContentClass && [contentClass instancesRespondToSelector:@selector(initWithLayer:)];
    BOOL available = hasScrollClass && hasContentClass && hasInitializer && hasFixUp && hasOverflowContentView && contentInitializer;

    if (!LIBNativeOverflowScrollingAvailabilityReported) {
        LIBNativeOverflowScrollingAvailabilityReported = 1;
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-availability", 4,
                @"available=%d scrollViewClass=%d contentViewClass=%d initializer=%@ fixUpViewAfterInsertion=%d setOverflowContentView=%d contentInitWithLayer=%d",
                (int)available, (int)hasScrollClass, (int)hasContentClass,
                initializer != 0 ? NSStringFromSelector(initializer) : @"none",
                (int)hasFixUp, (int)hasOverflowContentView, (int)contentInitializer);
        }
        if (hasScrollClass && [LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-capabilities", 4,
                @"setWebBrowserView=%d setWebDocumentView=%d setNode=%d node=%d overflowContentView=%d prepareForRemoval=%d setBeingRemoved=%d contentReplaceLayer=%d",
                (int)[scrollClass instancesRespondToSelector:@selector(setWebBrowserView:)],
                (int)[scrollClass instancesRespondToSelector:@selector(setWebDocumentView:)],
                (int)[scrollClass instancesRespondToSelector:@selector(setNode:)],
                (int)[scrollClass instancesRespondToSelector:@selector(node)],
                (int)[scrollClass instancesRespondToSelector:@selector(overflowContentView)],
                (int)[scrollClass instancesRespondToSelector:@selector(prepareForRemoval)],
                (int)[scrollClass instancesRespondToSelector:@selector(setBeingRemoved:)],
                (int)(hasContentClass && [contentClass instancesRespondToSelector:@selector(_replaceLayer:)]));
        }
        if (hasScrollClass && !hasInitializer && [LIBDiagnostics isCategoryEnabled:1]) {
            NSMutableArray *selectors = [NSMutableArray array];
            Class cursor = scrollClass;
            while (cursor != Nil && cursor != [UIScrollView class]) {
                unsigned int count = 0;
                Method *methods = class_copyMethodList(cursor, &count);
                unsigned int index;
                for (index = 0; index < count; index++) {
                    NSString *name = NSStringFromSelector(method_getName(methods[index]));
                    if ([name hasPrefix:@"init"] || [name rangeOfString:@"ayer"].location != NSNotFound) {
                        [selectors addObject:[NSString stringWithFormat:@"%@:%@", NSStringFromClass(cursor), name]];
                    }
                }
                if (methods != NULL) {
                    free(methods);
                }
                cursor = class_getSuperclass(cursor);
            }
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-selectors", 4,
                @"count=%lu selectors=%@", (unsigned long)[selectors count],
                [selectors count] != 0 ? [selectors componentsJoinedByString:@" "] : @"none");
        }
    }
    return available;
}

unsigned long long LIBDeviceProfileBudget(unsigned long long smallDeviceBytes, unsigned long long largeDeviceBytes)
{
    if ([LWKDeviceProfile effectiveMemoryBytes] <= 0x2fffffffULL) {
        return smallDeviceBytes;
    }
    return largeDeviceBytes;
}

UIGestureRecognizer *LIBScrollViewPanGestureRecognizer(UIScrollView *scrollView)
{
    if (![scrollView respondsToSelector:@selector(panGestureRecognizer)]) {
        return nil;
    }
    return [scrollView performSelector:@selector(panGestureRecognizer)];
}

CGRect LIBDirectionalTileCoverageRect(CGRect visibleRect, BOOL directional, int direction)
{
    CGFloat marginLeft = visibleRect.size.width / 4.0;
    CGFloat marginTop = visibleRect.size.height / 2.0;
    CGFloat marginRight = visibleRect.size.height / 2.0;
    CGFloat marginBottom = visibleRect.size.width / 4.0;

    if (directional) {
        switch (direction) {
        case 0:
            marginTop = (visibleRect.size.height * 3.0) / 4.0;
            marginRight = visibleRect.size.height / 4.0;
            break;
        case 1:
            marginTop = visibleRect.size.height / 4.0;
            marginRight = (visibleRect.size.height * 3.0) / 4.0;
            break;
        case 2:
            marginBottom = (visibleRect.size.width * 3.0) / 8.0;
            marginLeft = visibleRect.size.width / 8.0;
            break;
        case 3:
            marginBottom = visibleRect.size.width / 8.0;
            marginLeft = (visibleRect.size.width * 3.0) / 8.0;
            break;
        }
    }
    return CGRectMake(visibleRect.origin.x - marginBottom,
                      visibleRect.origin.y - marginTop,
                      visibleRect.size.width + marginBottom + marginLeft,
                      visibleRect.size.height + marginTop + marginRight);
}

unsigned int LIBScrollInvariantTotal(void)
{
    return LIBScrollInvariants + LIBScrollInvariantZoomClamped +
           LIBScrollInvariantTapErasedByScroll + LIBScrollInvariantOverflowViewDetached;
}

void LIBReportScrollInvariants(NSString *reason)
{
    unsigned int total = LIBScrollInvariantTotal();
    if (total != LIBScrollInvariantReportedTotal) {
        LIBScrollInvariantReportedTotal = total;
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogInternal(1, @"scroll-invariants",
                @"reason=%@ bounceWithoutContent=%u zoomClamped=%u tapErasedByScroll=%u overflowViewDetached=%u offsetClampLag=%u tapErasedWhileScrollIdle=%u worstBounceOverscroll=%.2f worstErasedTapTravel=%.2f",
                reason, LIBScrollInvariants, LIBScrollInvariantZoomClamped,
                LIBScrollInvariantTapErasedByScroll, LIBScrollInvariantOverflowViewDetached,
                LIBScrollInvariantOffsetClampLag, LIBScrollInvariantTapErasedWhileScrollIdle,
                LIBScrollInvariantWorstBounceOverscroll, LIBScrollInvariantWorstErasedTapTravel);
        }
    }
}

NSString *LIBDiagnosticURLScheme(NSURL *url)
{
    NSString *scheme = [[url scheme] lowercaseString];
    if ([scheme length] == 0) {
        return @"none";
    }
    return scheme;
}

NSError *LIBWebViewHostError(unsigned int code, NSString *description)
{
    NSDictionary *userInfo = [NSDictionary dictionaryWithObject:description
                                                         forKey:NSLocalizedDescriptionKey];
    return [NSError errorWithDomain:LWKPageErrorDomain code:(NSInteger)code userInfo:userInfo];
}

NSString *LIBSmokeTestEndpointFromEnvironment(NSString *key)
{
    NSString *value = [[[NSProcessInfo processInfo] environment] objectForKey:key];
    value = [value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (![value isKindOfClass:[NSString class]] || [value length] == 0) {
        return nil;
    }
    NSURL *url = [NSURL URLWithString:value];
    if (![[[url scheme] lowercaseString] isEqualToString:@"https"]) {
        return nil;
    }
    if ([[url host] length] == 0) {
        return nil;
    }
    if ([[url user] length] != 0 || [[url password] length] != 0) {
        return nil;
    }
    return value;
}

NSString *LIBSmokeTestEscapedAttributeValue(NSString *value)
{
    NSMutableString *escaped = [[value mutableCopy] autorelease];
    [escaped replaceOccurrencesOfString:@"&" withString:@"&amp;" options:0
                                 range:NSMakeRange(0, [escaped length])];
    [escaped replaceOccurrencesOfString:@"\"" withString:@"&quot;" options:0
                                 range:NSMakeRange(0, [escaped length])];
    [escaped replaceOccurrencesOfString:@"<" withString:@"&lt;" options:0
                                 range:NSMakeRange(0, [escaped length])];
    [escaped replaceOccurrencesOfString:@">" withString:@"&gt;" options:0
                                 range:NSMakeRange(0, [escaped length])];
    return escaped;
}

NSString *LIBSmokeTestMarkupByInjectingEndpoint(NSString *markup, NSString *metaName, NSString *endpoint)
{
    if ([endpoint length] == 0) {
        return markup;
    }
    NSString *marker = [NSString stringWithFormat:@"<meta name=\"%@\" content=\"\">", metaName];
    if ([markup rangeOfString:marker].location == NSNotFound) {
        return markup;
    }
    NSString *replacement = [NSString stringWithFormat:@"<meta name=\"%@\" content=\"%@\">",
                             metaName, LIBSmokeTestEscapedAttributeValue(endpoint)];
    return [markup stringByReplacingOccurrencesOfString:marker withString:replacement];
}

BOOL LIBLocationIsWithinTapSlop(CGPoint start, CGPoint current)
{
    CGFloat dx = current.x - start.x;
    CGFloat dy = current.y - start.y;
    return dx * dx + dy * dy <= 100.0;
}

float LIBDistanceBetweenPoints(CGPoint start, CGPoint current)
{
    CGFloat dx = current.x - start.x;
    CGFloat dy = current.y - start.y;
    return (float)sqrt(dx * dx + dy * dy);
}

BOOL LIBNodeAcceptsKeyboardInput(id node)
{
    id<LIBWebDOMNodeAccess> domNode = (id<LIBWebDOMNodeAccess>)node;
    if (node == nil) {
        return NO;
    }
    if ([domNode respondsToSelector:@selector(disabled)] && [domNode disabled]) {
        return NO;
    }
    if ([domNode respondsToSelector:@selector(readOnly)] && [domNode readOnly]) {
        return NO;
    }
    if ([domNode isContentEditable]) {
        return YES;
    }
    NSString *name = [domNode nodeName];
    if ([name length] == 0) {
        return NO;
    }
    if ([name caseInsensitiveCompare:@"TEXTAREA"] == NSOrderedSame) {
        return YES;
    }
    if ([name caseInsensitiveCompare:@"INPUT"] == NSOrderedSame &&
        [domNode respondsToSelector:@selector(_isTextField)]) {
        return [domNode _isTextField];
    }
    return NO;
}

BOOL LIBNodeUsesSecureTextEntry(id node)
{
    id<LIBWebDOMNodeAccess> domNode = (id<LIBWebDOMNodeAccess>)node;
    NSString *name = [domNode nodeName];
    if ([name length] == 0 || [name caseInsensitiveCompare:@"INPUT"] != NSOrderedSame) {
        return NO;
    }
    if (![domNode respondsToSelector:@selector(type)]) {
        return NO;
    }
    NSString *type = [domNode type];
    if ([type length] == 0) {
        return NO;
    }
    return [type caseInsensitiveCompare:@"password"] == NSOrderedSame;
}

unsigned int LIBIndexOfLayerInSuperlayer(CALayer *layer)
{
    CALayer *superlayer = [layer superlayer];
    if (superlayer == nil) {
        return UINT_MAX;
    }
    NSArray *sublayers = [superlayer sublayers];
    unsigned int index;
    for (index = 0; index < [sublayers count]; index++) {
        if ([sublayers objectAtIndex:index] == layer) {
            return index;
        }
    }
    return UINT_MAX;
}

BOOL LIBRestoreLayerParent(CALayer *layer, CALayer *parent, unsigned int index)
{
    if (layer == nil || parent == nil || [layer superlayer] == parent) {
        return NO;
    }
    unsigned int count = (unsigned int)[[parent sublayers] count];
    unsigned int target = index;
    if (target == UINT_MAX) {
        target = count;
    } else if (target > count) {
        target = count;
    }
    [parent insertSublayer:layer atIndex:target];
    return YES;
}

NSString *LIBDiagnosticSingleLineString(id value, unsigned int maxLength)
{
    if (![value isKindOfClass:[NSString class]]) {
        return @"";
    }
    NSMutableString *string = [[value mutableCopy] autorelease];
    [string replaceOccurrencesOfString:@"\r" withString:@" " options:0
                                 range:NSMakeRange(0, [string length])];
    [string replaceOccurrencesOfString:@"\n" withString:@" " options:0
                                 range:NSMakeRange(0, [string length])];
    [string replaceOccurrencesOfString:@"\t" withString:@" " options:0
                                 range:NSMakeRange(0, [string length])];
    if (maxLength < [string length]) {
        [string deleteCharactersInRange:NSMakeRange(maxLength, [string length] - maxLength)];
    }
    return string;
}

BOOL LIBErrorRepresentsHandledContent(NSError *error)
{
    if (![[error domain] isEqualToString:@"WebKitErrorDomain"]) {
        return NO;
    }
    return [error code] == 204;
}

NSString *LIBJavaScriptStringLiteral(NSString *string)
{
    NSMutableString *literal = [NSMutableString stringWithString:@"\""];
    unsigned int index;
    for (index = 0; index < [string length]; index++) {
        unichar character = [string characterAtIndex:index];
        if (character == 8) {
            [literal appendString:@"\\b"];
        } else if (character == 9) {
            [literal appendString:@"\\t"];
        } else if (character == 10) {
            [literal appendString:@"\\n"];
        } else if (character == 12) {
            [literal appendString:@"\\f"];
        } else if (character == 13) {
            [literal appendString:@"\\r"];
        } else if (character == 0x22) {
            [literal appendString:@"\\\""];
        } else if (character == 0x5c) {
            [literal appendString:@"\\\\"];
        } else if (character < 0x20 || character == 0x2028 || character == 0x2029) {
            [literal appendFormat:@"\\u%04x", character];
        } else {
            [literal appendFormat:@"%C", character];
        }
    }
    [literal appendString:@"\""];
    return literal;
}

@implementation LIBWebViewHost

@dynamic autocapitalizationType;
@dynamic autocorrectionType;
@dynamic keyboardType;
@dynamic keyboardAppearance;
@dynamic returnKeyType;
@dynamic enablesReturnKeyAutomatically;

- (id)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self == nil) {
        return nil;
    }

    [self setBackgroundColor:[UIColor clearColor]];
    [self setOpaque:NO];
    [self setUserInteractionEnabled:YES];
    [self setMultipleTouchEnabled:YES];
    [[self layer] setMasksToBounds:YES];

    _scrollView = [[UIScrollView alloc] initWithFrame:[self bounds]];
    [_scrollView setAutoresizingMask:UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight];
    [_scrollView setOpaque:NO];
    [_scrollView setBackgroundColor:[UIColor clearColor]];
    if ([_scrollView respondsToSelector:@selector(_setShowsBackgroundShadow:)]) {
        [_scrollView _setShowsBackgroundShadow:YES];
    }
    [_scrollView setCanCancelContentTouches:YES];
    [_scrollView setDelaysContentTouches:NO];
    [_scrollView setDirectionalLockEnabled:YES];
    [_scrollView setBounces:YES];
    [_scrollView setAlwaysBounceVertical:NO];
    [_scrollView setAlwaysBounceHorizontal:NO];
    [_scrollView setBouncesZoom:NO];
    [_scrollView setMinimumZoomScale:1.0f];
    [_scrollView setMaximumZoomScale:5.0f];
    [_scrollView setScrollsToTop:YES];
    [_scrollView setShowsHorizontalScrollIndicator:YES];
    [_scrollView setShowsVerticalScrollIndicator:YES];
    [_scrollView setDelegate:self];
    [self configureScrollGesturePriority];

    _documentSize = [self bounds].size;

    _documentHostView = [[LIBWAKDocumentHostView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, _documentSize.width, _documentSize.height)];
    [(LIBWAKDocumentHostView *)_documentHostView setEventTarget:self];
    [_documentHostView setBackgroundColor:[UIColor whiteColor]];
    [_documentHostView setOpaque:YES];
    [_documentHostView setMultipleTouchEnabled:YES];
    [[_documentHostView layer] setMasksToBounds:YES];
    [self setDocumentHostViewOrigin];
    [_scrollView addSubview:_documentHostView];
    [_scrollView setContentSize:_documentSize];
    [self addSubview:_scrollView];

    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGRect bounds = [self bounds];
        CGRect scrollBounds = [_scrollView bounds];
        CGSize contentSize = [_scrollView contentSize];
        LIBDiagnosticLogBoundedInternal(1, @"host-init", 8,
            @"host=%p bounds=(%.2f,%.2f %.2fx%.2f) viewport=(%.2fx%.2f) contentSize=(%.2fx%.2f) bounces=%d vertical=%d horizontal=%d",
            self, (double)bounds.origin.x, (double)bounds.origin.y,
            (double)bounds.size.width, (double)bounds.size.height,
            (double)scrollBounds.size.width, (double)scrollBounds.size.height,
            (double)contentSize.width, (double)contentSize.height,
            (int)[_scrollView bounces], (int)[_scrollView alwaysBounceVertical],
            (int)[_scrollView alwaysBounceHorizontal]);
    }

    _title = [@"Untitled" copy];
    _documentVisibleRect = [self bounds];
    _layoutViewportRect = [self bounds];
    _lastScrollOffset = CGPointZero;
    _lastZoomScale = 1.0f;
    _keyboardFrameInScreenCoordinates = CGRectNull;
    _pageActive = YES;
    _constrainedSubresourcePolicyEnabled = YES;

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(keyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
    [center addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];

    LWKRuntimeMetricsRecordCheckpoint(4);
    NSLog(@"[WebKitLegacy] initializing repository engine");
    LegacyIOSWebKitInitialize();
    LWKRuntimeMetricsRecordCheckpoint(5);
    NSLog(@"[WebKitLegacy] repository engine initialized");

    LIBLockRepositoryWebThread();
    LegacyIOSWebView *webView = [[LegacyIOSWebView alloc] initWithFrame:[_documentHostView bounds]
                                                             frameName:nil
                                                             groupName:@"org.webkit.LightKit"];
    LWKRuntimeMetricsRecordCheckpoint(6);
    LegacyIOSWAKWindow *wakWindow = [[LegacyIOSWAKWindow alloc] initWithLayer:[_documentHostView layer]];
    LWKRuntimeMetricsRecordCheckpoint(7);

    if (webView == nil || wakWindow == nil) {
        NSLog(@"[WebKitLegacy] repository view initialization failed");
        [wakWindow release];
        [webView release];
        [self installUnavailableLabel];
    } else {
        [webView _setBrowserUserAgentProductVersion:@"18.7" buildVersion:@"" bundleVersion:@"604.1"];
        LegacyIOSWebPreferences *preferences = [webView preferences];
        BOOL beforeAllowsInline = [preferences mediaPlaybackAllowsInline];
        BOOL beforeRequiresAttribute = [preferences inlineMediaPlaybackRequiresPlaysInlineAttribute];
        BOOL beforeVideoGesture = [preferences videoPlaybackRequiresUserGesture];
        BOOL beforeAudioGesture = [preferences audioPlaybackRequiresUserGesture];
        BOOL beforeUsesPageCache = [webView usesPageCache];
        [preferences setMediaPlaybackAllowsInline:YES];
        [preferences setInlineMediaPlaybackRequiresPlaysInlineAttribute:NO];
        [preferences setVideoPlaybackRequiresUserGesture:YES];
        [preferences setAudioPlaybackRequiresUserGesture:YES];
        [webView setUsesPageCache:NO];
        [webView _setAsyncOverflowScrollingEnabledForLegacyIOS:YES];
        [webView _setTouchEventEmulationEnabledForLegacyIOS:YES];

        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"media-preferences", 8,
                @"deviceOS=%@ beforeAllowsInline=%d beforeRequiresAttribute=%d allowsInline=%d requiresAttribute=%d beforeVideoGesture=%d videoGesture=%d beforeAudioGesture=%d audioGesture=%d beforeUsesPageCache=%d usesPageCache=%d",
                [[UIDevice currentDevice] systemVersion], (int)beforeAllowsInline,
                (int)beforeRequiresAttribute, (int)[preferences mediaPlaybackAllowsInline],
                (int)[preferences inlineMediaPlaybackRequiresPlaysInlineAttribute],
                (int)beforeVideoGesture, (int)[preferences videoPlaybackRequiresUserGesture],
                (int)beforeAudioGesture, (int)[preferences audioPlaybackRequiresUserGesture],
                (int)beforeUsesPageCache, (int)[webView usesPageCache]);
        }

        CGSize viewport = [_scrollView bounds].size;
        CGRect fixedLayoutRect = CGRectMake(0.0f, 0.0f, viewport.width, viewport.height);
        BOOL fixedLayoutApplied = viewport.width > 0.0f && viewport.height > 0.0f;
        if (fixedLayoutApplied) {
            [webView _setFixedLayoutSize:viewport];
            [webView _setCustomFixedPositionLayoutRect:fixedLayoutRect];
        }
        if ([LIBDiagnostics isCategoryEnabled:8]) {
            LIBDiagnosticLogBoundedInternal(8, @"fixed-position-layout-init", 8,
                @"rect=(%.2f,%.2f %.2fx%.2f) deferred=%d",
                (double)fixedLayoutRect.origin.x, (double)fixedLayoutRect.origin.y,
                (double)fixedLayoutRect.size.width, (double)fixedLayoutRect.size.height,
                fixedLayoutApplied ? 0 : 1);
        }

        _webView = webView;
        _wakWindow = wakWindow;

        _nativeOverflowScrollViews = [[NSMutableSet alloc] init];
        _nativeOverflowScrollViewsPendingInsertion = [[NSMutableSet alloc] init];
        _nativeOverflowScrollViewsPendingDeletion = [[NSMutableArray alloc] init];
        _nativeOverflowScrollViewsInInteraction = [[NSMutableSet alloc] init];
        _pendingNativeOverflowScrollUpdates = [[NSMutableDictionary alloc] init];
        _nativeOverflowScrollUpdatesInFlight = [[NSMutableSet alloc] init];

        [webView _setUIKitDelegate:self];
        [webView setFrameLoadDelegate:(id<WebFrameLoadDelegate>)self];
        [webView setPolicyDelegate:(id<WebPolicyDelegate>)self];
        if (_constrainedSubresourcePolicyEnabled) {
            [webView setResourceLoadDelegate:(id<WebResourceLoadDelegate>)self];
        }
        [wakWindow setContentView:webView];

        _textInteractionController = [[LIBTextInteractionController alloc] initWithWebView:webView
                                                                         documentHostView:_documentHostView
                                                                           menuResponder:self];

        if ([LIBDiagnostics isCategoryEnabled:1]) {
            BOOL available = LIBNativeOverflowScrollingIsAvailable();
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-availability", 8,
                @"available=%d scrollClass=%@ contentClass=%@",
                (int)available, NSStringFromClass(LIBNativeOverflowScrollViewClass()),
                NSStringFromClass(LIBNativeOverflowContentViewClass()));
        }

        [center addObserver:self selector:@selector(progressStarted:)
                       name:WebViewProgressStartedNotification object:webView];
        [center addObserver:self selector:@selector(progressEstimateChanged:)
                       name:WebViewProgressEstimateChangedNotification object:webView];

        [self setNeedsLayout];
        LWKRuntimeMetricsRecordCheckpoint(8);
        NSLog(@"[WebKitLegacy] repository view initialized");
    }

    return self;
}

- (void)installUnavailableLabel
{
    _unavailableLabel = [[UILabel alloc] initWithFrame:[self bounds]];
    [_unavailableLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight];
    [_unavailableLabel setBackgroundColor:[UIColor whiteColor]];
    [_unavailableLabel setTextColor:[UIColor darkGrayColor]];
    [_unavailableLabel setFont:[UIFont systemFontOfSize:14.0f]];
    [_unavailableLabel setNumberOfLines:0];
    [_unavailableLabel setUserInteractionEnabled:NO];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
#pragma clang diagnostic ignored "-Wenum-conversion"
    [_unavailableLabel setTextAlignment:UITextAlignmentCenter];
#pragma clang diagnostic pop
    [_unavailableLabel setText:[self unavailableReason]];
    [self addSubview:_unavailableLabel];
}

- (id)nativeView
{
    return self;
}

- (BOOL)isRepositoryWebKitAvailable
{
    return _webView != nil && _wakWindow != nil;
}

- (BOOL)isEngineAvailable
{
    return [self isRepositoryWebKitAvailable];
}

- (NSString *)unavailableReason
{
    return @"Repository WebKitLegacy/WAK failed to initialize";
}

- (void)discardForMemoryPressure
{
    [self discardPageForMemoryPressure];
}

- (void)setActive:(BOOL)active
{
    [self setPageActive:active];
}

+ (void)releaseMemoryAfterDiscardingPage
{
    [LegacyIOSWebView _releaseMemoryNow];
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogBoundedInternal(0x10, @"discarded-page-memory-release", 0x40,
            @"critical=1 queued=1 synchronous=0 uiBlocked=0");
    }
}

- (void)discardPageForMemoryPressure
{
    if (_pageDiscardPending || _repositoryPageDiscarded) {
        return;
    }
    if (_webView == nil && _wakWindow == nil) {
        return;
    }
    _pageDiscardPending = YES;
    [NSObject cancelPreviousPerformRequestsWithTarget:self];
    [_memoryPressureTimer invalidate];
    _memoryPressureTimer = nil;
    [self setPageActive:NO];
    [_textInteractionController invalidate];
    [self removeAllNativeOverflowScrollViews];
    [self replaceAcceleratedRootLayer:nil];
    LegacyIOSWebView *webView = _webView;
    id wakWindow = _wakWindow;
    unsigned long long residentBytes = LIBCurrentResidentMemorySize();
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogBoundedInternal(0x10, @"inactive-page-discard", 0x40,
            @"host=%p residentBytes=%llu queued=1 uiBlocked=0", self, residentBytes);
    }
    LIBRunOnRepositoryWebThread(self, ^{
        if (webView != nil) {
            [webView _endLegacyIOSOverflowScroll];
            [webView setResourceLoadDelegate:nil];
            [webView setFrameLoadDelegate:nil];
            [webView setPolicyDelegate:nil];
            [webView _setUIKitDelegate:nil];
            [webView close];
            _webView = nil;
            [webView release];
        }
        if (wakWindow != nil) {
            [wakWindow setVisible:NO];
            [wakWindow setRootLayer:nil];
            [wakWindow close];
            _wakWindow = nil;
            [wakWindow release];
        }
        _repositoryPageDiscarded = YES;
        if ([LIBDiagnostics isCategoryEnabled:0x10]) {
            LIBDiagnosticLogBoundedInternal(0x10, @"inactive-page-discard-complete", 0x40,
                @"host=%p residentBytes=%llu uiBlocked=0", self, LIBCurrentResidentMemorySize());
        }
    });
}

- (void)setPageActive:(BOOL)active
{
    if (_pageActive == active) {
        return;
    }
    _pageActive = active;
    if (_webView != nil) {
        BOOL mediaSuspended = !active;
        _mediaPlaybackSuspended = mediaSuspended;
        LegacyIOSWebView *webView = _webView;
        LIBRunOnRepositoryWebThread(self, ^{
            [webView _setIsVisible:active];
            if (mediaSuspended) {
                [webView suspendAllMediaPlayback];
            } else {
                [webView resumeAllMediaPlayback];
            }
        });
    }
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogBoundedInternal(0x10, @"page-activity", 0x40,
            @"host=%p active=%d mediaSuspended=%d", self, (int)_pageActive,
            (int)_mediaPlaybackSuspended);
    }
    [self updateMemoryPressureTimer];
}

- (void)updateMemoryPressureTimer
{
    BOOL shouldRun = _pageActive && [self window] != nil && [self isRepositoryWebKitAvailable];
    if (shouldRun) {
        if (_memoryPressureTimer == nil) {
            _memoryPressureTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                                    target:self
                                                                  selector:@selector(memoryPressureTimerFired:)
                                                                  userInfo:nil
                                                                   repeats:YES];
            if ([LIBDiagnostics isCategoryEnabled:0x10]) {
                LIBDiagnosticLogBoundedInternal(0x10, @"footprint-monitor", 0x40,
                    @"host=%p action=start intervalSeconds=%.1f", self, 1.0);
            }
        }
    } else {
        [_memoryPressureTimer invalidate];
        _memoryPressureTimer = nil;
    }
}

- (void)memoryPressureTimerFired:(id)timer
{
    if (timer == _memoryPressureTimer && _pageActive && [self window] != nil &&
        [self isRepositoryWebKitAvailable]) {
        BOOL interacting = _scrollingByUser || _zoomingByUser || [_scrollView isTracking] ||
                           [_scrollView isDragging] || [_scrollView isDecelerating];
        if (interacting && [LIBDiagnostics isCategoryEnabled:0x10]) {
            LIBDiagnosticLogRateLimitedInternal(0x10, @"footprint-monitor-interaction", 0x10,
                @"action=check scrolling=%d zooming=%d tracking=%d dragging=%d decelerating=%d",
                (int)_scrollingByUser, (int)_zoomingByUser, (int)[_scrollView isTracking],
                (int)[_scrollView isDragging], (int)[_scrollView isDecelerating]);
        }
        [LegacyIOSWebView _checkMemoryPressureForLegacyIOS];
        [self updatePageActivityDeferralForMemoryPressure];
        [self updateBackendResponsivenessHeartbeatOnMainThread];
    } else {
        [self updateMemoryPressureTimer];
    }
}

- (void)updateBackendResponsivenessHeartbeatOnMainThread
{
    if (!(_pageActive && [self window] != nil && [self isRepositoryWebKitAvailable])) {
        return;
    }
    double now = CACurrentMediaTime();
    if (!_backendResponsivenessHeartbeatPending) {
        if (_backendResponsivenessHeartbeatLastScheduledTime == 0.0 ||
            now - _backendResponsivenessHeartbeatLastScheduledTime >= 2.0) {
            _backendResponsivenessHeartbeatPending = YES;
            _backendResponsivenessHeartbeatEnqueueTime = now;
            _backendResponsivenessHeartbeatLastScheduledTime = now;
            _backendResponsivenessTerminationAttemptCount = 0;
            _backendResponsivenessHeartbeatGeneration++;
            unsigned int generation = _backendResponsivenessHeartbeatGeneration;
            LegacyIOSWebView *webView = _webView;
            LIBRunOnRepositoryWebThread(self, ^{
                NSNumber *number = [[NSNumber alloc] initWithUnsignedInteger:generation];
                [webView performSelectorOnMainThread:@selector(completeBackendResponsivenessHeartbeatOnMainThread:)
                                          withObject:number
                                       waitUntilDone:NO];
                [number release];
            });
        }
    } else {
        double age = now - _backendResponsivenessHeartbeatEnqueueTime;
        double threshold = (double)_backendResponsivenessTerminationAttemptCount * 3.0 + 8.0;
        if (threshold <= age) {
            _backendResponsivenessTerminationAttemptCount++;
            BOOL deferred = _pageActivityDeferredForMemoryPressure;
            if (!deferred) {
                deferred = [LegacyIOSWebView _shouldDeferPageActivityForLegacyIOS];
            }
            BOOL emergency = [LegacyIOSWebView _isUnderEmergencyMemoryPressureForLegacyIOS];
            BOOL interruptJavaScript = deferred && emergency;
            if (interruptJavaScript) {
                [LegacyIOSWebView _requestJavaScriptTerminationForLegacyIOS];
            }
            if ([LIBDiagnostics isCategoryEnabled:0x100]) {
                LIBDiagnosticLogInternal(0x100, @"backend-responsiveness-watchdog",
                    @"generation=%lu attempt=%lu ageSeconds=%.3f loading=%d pressureDeferred=%d emergencyPressure=%d action=%@ uiBlocked=0",
                    (unsigned long)_backendResponsivenessHeartbeatGeneration,
                    (unsigned long)_backendResponsivenessTerminationAttemptCount, age,
                    (int)_loading, (int)deferred, (int)emergency,
                    interruptJavaScript ? @"interrupt-javascript" : @"observe-backlog");
            }
        }
    }
}

- (void)completeBackendResponsivenessHeartbeatOnMainThread:(id)generationNumber
{
    unsigned int generation = (unsigned int)[generationNumber unsignedIntegerValue];
    if (generation != _backendResponsivenessHeartbeatGeneration) {
        return;
    }
    double queueMs = 0.0;
    if (_backendResponsivenessHeartbeatEnqueueTime != 0.0) {
        queueMs = CACurrentMediaTime() - _backendResponsivenessHeartbeatEnqueueTime;
    }
    unsigned int attempts = _backendResponsivenessTerminationAttemptCount;
    _backendResponsivenessHeartbeatPending = NO;
    _backendResponsivenessHeartbeatEnqueueTime = 0.0;
    _backendResponsivenessTerminationAttemptCount = 0;
    if ((queueMs >= 0.1 || attempts != 0) && [LIBDiagnostics isCategoryEnabled:0x100]) {
        LIBDiagnosticLogBoundedInternal(0x100, @"backend-responsiveness-heartbeat", 0x200,
            @"generation=%lu queueMs=%.3f terminationAttempts=%lu loading=%d uiBlocked=0",
            (unsigned long)generation, queueMs * 1000.0, (unsigned long)attempts, (int)_loading);
    }
}

- (void)setPageActivityDeferredForMemoryPressure:(BOOL)deferred
{
    if (_pageActivityDeferredForMemoryPressure == deferred) {
        return;
    }
    BOOL previous = _pageActivityDeferredForMemoryPressure;
    _pageActivityDeferredForMemoryPressure = deferred;
    unsigned int generation = ++_pageActivityDeferralGeneration;
    _pageActivityDeferralWatchdogAttemptCount = 0;
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        [webView _setPageActivityDeferredForLegacyIOS:deferred];
        NSDictionary *result = [[NSDictionary alloc] initWithObjectsAndKeys:
            [NSNumber numberWithUnsignedInteger:generation], @"generation",
            [NSNumber numberWithBool:deferred], @"deferred", nil];
        [self performSelectorOnMainThread:@selector(completePageActivityDeferralOnMainThread:)
                               withObject:result
                            waitUntilDone:NO];
        [result release];
    });
    if (deferred) {
        [self performSelector:@selector(checkPageActivityDeferralApplyWatchdogOnMainThread:)
                   withObject:[NSNumber numberWithUnsignedInteger:generation]
                   afterDelay:2.0
                      inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];
    }
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogInternal(0x10, @"page-activity-deferral",
            @"previous=%d deferred=%d generation=%lu loading=%d async=1 uiBlocked=0",
            (int)previous, (int)deferred, (unsigned long)generation, (int)_loading);
    }
}

- (void)completePageActivityDeferralOnMainThread:(id)result
{
    unsigned int generation = (unsigned int)[[result objectForKey:@"generation"] unsignedIntegerValue];
    BOOL deferred = [[result objectForKey:@"deferred"] boolValue];
    _pageActivityDeferredInEngine = deferred;
    if (_pageActivityDeferralAcknowledgedGeneration < generation) {
        _pageActivityDeferralAcknowledgedGeneration = generation;
    }
    if (generation == _pageActivityDeferralGeneration) {
        _pageActivityDeferralWatchdogAttemptCount = 0;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogBoundedInternal(0x10, @"page-activity-deferral-ack", 0x100,
            @"generation=%lu currentGeneration=%lu deferred=%d desired=%d",
            (unsigned long)generation, (unsigned long)_pageActivityDeferralGeneration,
            (int)deferred, (int)_pageActivityDeferredForMemoryPressure);
    }
}

- (void)checkPageActivityDeferralApplyWatchdogOnMainThread:(id)generationNumber
{
    unsigned int generation = (unsigned int)[generationNumber unsignedIntegerValue];
    if (generation == _pageActivityDeferralGeneration &&
        _pageActivityDeferredForMemoryPressure &&
        _pageActivityDeferralAcknowledgedGeneration < generation) {
        unsigned long long residentBytes = LIBCurrentResidentMemorySize();
        _pageActivityDeferralWatchdogAttemptCount++;
        BOOL emergency = [LegacyIOSWebView _isUnderEmergencyMemoryPressureForLegacyIOS];
        if (emergency) {
            [LegacyIOSWebView _requestJavaScriptTerminationForLegacyIOS];
        }
        if ([LIBDiagnostics isCategoryEnabled:0x10]) {
            LIBDiagnosticLogInternal(0x10, @"page-activity-deferral-watchdog",
                @"generation=%lu acknowledgedGeneration=%lu attempt=%lu delaySeconds=%.1f residentBytes=%llu emergencyPressure=%d action=%@ uiBlocked=0",
                (unsigned long)generation, (unsigned long)_pageActivityDeferralAcknowledgedGeneration,
                (unsigned long)_pageActivityDeferralWatchdogAttemptCount, 2.0, residentBytes,
                (int)emergency, emergency ? @"interrupt-javascript" : @"observe-backlog");
        }
        [self performSelector:@selector(checkPageActivityDeferralApplyWatchdogOnMainThread:)
                   withObject:generationNumber
                   afterDelay:2.0
                      inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];
    }
}

- (void)updatePageActivityDeferralForMemoryPressure
{
    if (![self isRepositoryWebKitAvailable]) {
        return;
    }
    BOOL shouldDefer = [LegacyIOSWebView _shouldDeferPageActivityForLegacyIOS];
    double now = CACurrentMediaTime();
    BOOL graceActive = !_loading && now < _pageActivityDeferralGraceDeadline;
    BOOL minimumGraceActive = graceActive && now < _pageActivityDeferralMinimumGraceDeadline;
    unsigned long long residentBytes = 0;
    if (shouldDefer && graceActive) {
        residentBytes = LIBCurrentResidentMemorySize();
    }
    unsigned long long softLimit = LIBDeviceProfileBudget(0xe800000ULL, 0x1a000000ULL);
    unsigned long long hardLimit = LIBDeviceProfileBudget(0xf800000ULL, 0x1d000000ULL);
    BOOL softLimitReached = residentBytes > softLimit;
    BOOL hardLimitReached = !minimumGraceActive && residentBytes > hardLimit;
    BOOL permitsActivity = NO;
    if (graceActive && !softLimitReached) {
        permitsActivity = !hardLimitReached;
    }
    BOOL deferActivity = NO;
    if (!_loading && shouldDefer) {
        deferActivity = !permitsActivity;
    }
    if (graceActive && shouldDefer && [LIBDiagnostics isCategoryEnabled:0x10]) {
        double remaining = _pageActivityDeferralGraceDeadline - now;
        double minimumRemaining = _pageActivityDeferralMinimumGraceDeadline - now;
        LIBDiagnosticLogBoundedInternal(0x10, @"page-activity-grace", 0x40,
            @"remainingSeconds=%.3f minimumRemainingSeconds=%.3f residentBytes=%llu softLimitBytes=%llu hardLimitBytes=%llu softLimitReached=%d hardLimitReached=%d permitsActivity=%d loading=%d",
            remaining > 0.0 ? remaining : 0.0, minimumRemaining > 0.0 ? minimumRemaining : 0.0,
            residentBytes, softLimit, hardLimit, (int)softLimitReached, (int)hardLimitReached,
            (int)permitsActivity, (int)_loading);
    }
    if (graceActive && !_pageActivityGraceUpdateScheduled) {
        _pageActivityGraceUpdateScheduled = YES;
        [self performSelector:@selector(updatePageActivityDeferralAfterDelayOnMainThread:)
                   withObject:nil
                   afterDelay:0.5];
    }
    if (_pageActivityDeferralGraceDeadline != 0.0 && !graceActive) {
        _pageActivityDeferralGraceDeadline = 0.0;
        _pageActivityDeferralMinimumGraceDeadline = 0.0;
    }
    [self setPageActivityDeferredForMemoryPressure:deferActivity];
}

- (void)updatePageActivityDeferralAfterDelayOnMainThread:(id)unused
{
    _pageActivityGraceUpdateScheduled = NO;
    [self updatePageActivityDeferralForMemoryPressure];
}

- (void)beginPageActivityDeferralGracePeriod:(double)duration
{
    double clamped = duration > 0.0 ? duration : 0.0;
    double minimum = clamped < 3.0 ? clamped : 3.0;
    double now = CACurrentMediaTime();
    if (_pageActivityDeferralGraceDeadline < now + clamped) {
        _pageActivityDeferralGraceDeadline = now + clamped;
    }
    if (_pageActivityDeferralMinimumGraceDeadline < now + minimum) {
        _pageActivityDeferralMinimumGraceDeadline = now + minimum;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogBoundedInternal(0x10, @"page-activity-grace-start", 0x10,
            @"durationSeconds=%.3f minimumDurationSeconds=%.3f deadline=%.3f minimumDeadline=%.3f loading=%d",
            clamped, minimum, _pageActivityDeferralGraceDeadline,
            _pageActivityDeferralMinimumGraceDeadline, (int)_loading);
    }
}

- (NSURL *)currentURL
{
    return _currentURL;
}

- (NSString *)title
{
    return _title;
}

- (float)estimatedProgress
{
    return _estimatedProgress;
}

- (BOOL)canGoBack
{
    return _canGoBack;
}

- (BOOL)canGoForward
{
    return _canGoForward;
}

- (BOOL)canBecomeFirstResponder
{
    return [self isRepositoryWebKitAvailable] && _editableElementFocused;
}

- (BOOL)canPerformAction:(SEL)action withSender:(id)sender
{
    if ([_textInteractionController canPerformMenuAction:action]) {
        return YES;
    }
    return [super canPerformAction:action withSender:sender];
}

- (void)copy:(id)sender
{
    [_textInteractionController copySelection:sender];
}

- (void)select:(id)sender
{
    [_textInteractionController selectWord:sender];
}

- (void)selectAll:(id)sender
{
    [_textInteractionController selectAllText:sender];
}

- (BOOL)becomeFirstResponder
{
    BOOL result = [super becomeFirstResponder];
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"first-responder", 0x80,
            @"action=become result=%d editableFocused=%d secure=%d keyboardVisible=%d",
            (int)result, (int)_editableElementFocused, (int)_secureTextEntry,
            (int)_keyboardVisible);
    }
    if (result) {
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }
    return result;
}

- (BOOL)resignFirstResponder
{
    BOOL result = [super resignFirstResponder];
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"first-responder", 0x80,
            @"action=resign result=%d editableFocused=%d secure=%d keyboardVisible=%d",
            (int)result, (int)_editableElementFocused, (int)_secureTextEntry,
            (int)_keyboardVisible);
    }
    if (result) {
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }
    return result;
}

- (BOOL)hasText
{
    return _editableElementFocused;
}

- (BOOL)isSecureTextEntry
{
    return _secureTextEntry;
}

- (void)insertText:(id)text
{
    if (!_editableElementFocused || [text length] == 0) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"insert-text-rejected", 0x40,
                @"editableFocused=%d length=%lu", (int)_editableElementFocused,
                (unsigned long)[text length]);
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"insert-text", 0x100,
            @"length=%lu secure=%d firstResponder=%d", (unsigned long)[text length],
            (int)_secureTextEntry, (int)[self isFirstResponder]);
    }
    double timestamp = CACurrentMediaTime();
    [self enqueueKeyEventType:4 text:text timeStamp:timestamp];
    [self enqueueKeyEventType:5 text:text timeStamp:timestamp];
}

- (void)deleteBackward
{
    if (!_editableElementFocused) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"delete-rejected", 0x40, @"editableFocused=0");
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"delete", 0x100,
            @"secure=%d firstResponder=%d", (int)_secureTextEntry,
            (int)[self isFirstResponder]);
    }
    double timestamp = CACurrentMediaTime();
    [self enqueueKeyEventType:4 text:@"\x7f" timeStamp:timestamp];
    [self enqueueKeyEventType:5 text:@"\x7f" timeStamp:timestamp];
}

- (CGRect)hostViewportRectConsideringKeyboard
{
    CGRect bounds = [self bounds];
    CGRect viewport = CGRectMake(0.0f, 0.0f, bounds.size.width, bounds.size.height);
    UIWindow *window = [self window];
    if (_keyboardVisible && [self isFirstResponder] && window != nil &&
        !CGRectIsNull(_keyboardFrameInScreenCoordinates)) {
        CGRect keyboardFrame = [window convertRect:_keyboardFrameInScreenCoordinates fromWindow:nil];
        CGRect intersection = CGRectIntersection(viewport, [self convertRect:keyboardFrame fromView:window]);
        if (!CGRectIsNull(intersection) && !CGRectIsEmpty(intersection)) {
            CGFloat height = CGRectGetMinY(intersection) - CGRectGetMinY(viewport);
            if (CGRectGetHeight(viewport) < height) {
                height = CGRectGetHeight(viewport);
            }
            viewport.size.height = height <= 0.0f ? 0.0f : height;
        }
    }
    return viewport;
}

- (CGRect)documentVisibleRectConsideringKeyboard
{
    CGRect visible = [self convertRect:[self hostViewportRectConsideringKeyboard] toView:_documentHostView];
    if (CGRectIsNull(visible) || CGRectIsInfinite(visible) ||
        isnan(visible.origin.x) || isnan(visible.origin.y) ||
        isnan(visible.size.width) || isnan(visible.size.height)) {
        CGFloat zoom = [_scrollView zoomScale];
        if (zoom < 0.25f) {
            zoom = 0.25f;
        }
        CGPoint offset = [_scrollView contentOffset];
        CGRect viewport = [self hostViewportRectConsideringKeyboard];
        visible = CGRectMake(offset.x / zoom, offset.y / zoom,
                             viewport.size.width / zoom, viewport.size.height / zoom);
    }
    visible = CGRectStandardize(visible);

    CGFloat width = visible.size.width > 0.0f ? visible.size.width : 0.0f;
    CGFloat documentWidth = _documentSize.width > 0.0f ? _documentSize.width : 0.0f;
    visible.size.width = width < documentWidth ? width : documentWidth;
    CGFloat height = visible.size.height > 0.0f ? visible.size.height : 0.0f;
    CGFloat documentHeight = _documentSize.height > 0.0f ? _documentSize.height : 0.0f;
    visible.size.height = height < documentHeight ? height : documentHeight;

    CGFloat maxX = _documentSize.width - visible.size.width;
    if (maxX < 0.0f) {
        maxX = 0.0f;
    }
    CGFloat x = visible.origin.x < maxX ? visible.origin.x : maxX;
    visible.origin.x = x > 0.0f ? x : 0.0f;
    CGFloat maxY = _documentSize.height - visible.size.height;
    if (maxY < 0.0f) {
        maxY = 0.0f;
    }
    CGFloat y = visible.origin.y < maxY ? visible.origin.y : maxY;
    visible.origin.y = y > 0.0f ? y : 0.0f;
    return visible;
}

- (void)configureScrollGesturePriority
{
    UIGestureRecognizer *recognizer = LIBScrollViewPanGestureRecognizer(_scrollView);
    if ([recognizer respondsToSelector:@selector(_setHysteresis:)]) {
        [recognizer _setHysteresis:12.0f];
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"scroll-gesture-hysteresis", 8,
                @"applied=1 panHysteresis=%.2f tapSlop=%.2f", 12.0, 10.0);
        }
    } else {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"scroll-gesture-hysteresis", 8,
                @"applied=0 reason=selector-unavailable tapSlop=%.2f", 10.0);
        }
    }
}

- (CGRect)layoutViewportRectForVisibleRect:(CGRect)visibleRect
{
    CGSize scrollBoundsSize = [_scrollView bounds].size;
    CGFloat width = scrollBoundsSize.width < _documentSize.width ? scrollBoundsSize.width : _documentSize.width;
    if (width < 0.0f) {
        width = 0.0f;
    }
    CGFloat height = scrollBoundsSize.height < _documentSize.height ? scrollBoundsSize.height : _documentSize.height;
    if (height < 0.0f) {
        height = 0.0f;
    }
    if (visibleRect.size.width > width) {
        width = visibleRect.size.width;
    }
    if (visibleRect.size.height > height) {
        height = visibleRect.size.height;
    }

    CGRect layoutRect = _layoutViewportRect;
    if (CGRectIsEmpty(layoutRect) ||
        !CGSizeEqualToSize(layoutRect.size, CGSizeMake(width, height))) {
        layoutRect.origin = visibleRect.origin;
        layoutRect.size = CGSizeMake(width, height);
    }

    if (CGRectGetMinX(layoutRect) > CGRectGetMinX(visibleRect)) {
        layoutRect.origin.x = CGRectGetMinX(visibleRect);
    } else if (CGRectGetMaxX(layoutRect) < CGRectGetMaxX(visibleRect)) {
        layoutRect.origin.x = CGRectGetMaxX(visibleRect) - layoutRect.size.width;
    }
    if (CGRectGetMinY(layoutRect) > CGRectGetMinY(visibleRect)) {
        layoutRect.origin.y = CGRectGetMinY(visibleRect);
    } else if (CGRectGetMaxY(layoutRect) < CGRectGetMaxY(visibleRect)) {
        layoutRect.origin.y = CGRectGetMaxY(visibleRect) - layoutRect.size.height;
    }

    CGFloat maxX = _documentSize.width - layoutRect.size.width;
    if (maxX < 0.0f) {
        maxX = 0.0f;
    }
    if (layoutRect.origin.x > maxX) {
        layoutRect.origin.x = maxX;
    }
    if (layoutRect.origin.x < 0.0f) {
        layoutRect.origin.x = 0.0f;
    }
    CGFloat maxY = _documentSize.height - layoutRect.size.height;
    if (maxY < 0.0f) {
        maxY = 0.0f;
    }
    if (layoutRect.origin.y > maxY) {
        layoutRect.origin.y = maxY;
    }
    if (layoutRect.origin.y < 0.0f) {
        layoutRect.origin.y = 0.0f;
    }
    return layoutRect;
}

- (void)setDocumentHostViewOrigin
{
    CGFloat zoom = [_scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    CGSize viewSize = [_documentHostView bounds].size;
    [_documentHostView setCenter:CGPointMake(viewSize.width * zoom * 0.5f,
                                             viewSize.height * zoom * 0.5f)];
}

- (void)updateDocumentHostGeometryForSize:(CGSize)size
{
    if (!_zoomingByUser && ![_scrollView isZooming]) {
        CGFloat zoom = [_scrollView zoomScale];
        if (zoom < 0.25f) {
            zoom = 0.25f;
        }
        CGRect bounds = CGRectMake(0.0f, 0.0f, size.width, size.height);
        CGSize contentSize = CGSizeMake(size.width * zoom, size.height * zoom);
        [_documentHostView setBounds:bounds];
        [self setDocumentHostViewOrigin];
        [_scrollView setContentSize:contentSize];
    } else {
        _documentGeometryWriteDeferredForZoom = YES;
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogRateLimitedInternal(1, @"document-geometry-defer", 8,
                @"document=(%.2fx%.2f) zoom=%.4f reason=zoom-in-flight",
                (double)size.width, (double)size.height,
                (double)[_scrollView zoomScale]);
        }
    }
}

- (void)applyDocumentSizeOnMainThread:(id)sizeValue
{
    CGSize viewport = [_scrollView bounds].size;
    CGSize requested = [sizeValue CGSizeValue];
    CGSize resolved = CGSizeMake(viewport.width > ceilf(requested.width) ? viewport.width : ceilf(requested.width),
                                 viewport.height > ceilf(requested.height) ? viewport.height : ceilf(requested.height));
    if (resolved.width <= 0.0f || resolved.height <= 0.0f) {
        resolved = viewport;
    }

    if (!CGSizeEqualToSize(resolved, _documentSize)) {
        CGSize previous = _documentSize;
        _documentSize = resolved;
        CGRect bounds = CGRectMake(0.0f, 0.0f, resolved.width, resolved.height);
        CGFloat zoom = [_scrollView zoomScale];
        if (zoom < 0.25f) {
            zoom = 0.25f;
        }
        CGSize scaled = CGSizeMake(resolved.width * zoom, resolved.height * zoom);
        BOOL boundsWrite = !CGRectEqualToRect([_documentHostView bounds], bounds);
        BOOL contentSizeWrite = !CGSizeEqualToSize([_scrollView contentSize], scaled);
        BOOL horizontalBounce = viewport.width < scaled.width;
        BOOL horizontalBounceWrite = (BOOL)[_scrollView alwaysBounceHorizontal] != horizontalBounce;

        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogInternal(1, @"document-size-apply",
                @"requested=(%.2fx%.2f) previous=(%.2fx%.2f) resolved=(%.2fx%.2f) viewport=(%.2fx%.2f) zoom=%.4f boundsWrite=%d contentSizeWrite=%d horizontalBounceWrite=%d horizontalBounce=%d",
                (double)requested.width, (double)requested.height,
                (double)previous.width, (double)previous.height,
                (double)resolved.width, (double)resolved.height,
                (double)viewport.width, (double)viewport.height, (double)zoom,
                (int)boundsWrite, (int)contentSizeWrite, (int)horizontalBounceWrite,
                (int)horizontalBounce);
        }

        if (boundsWrite || contentSizeWrite) {
            [self updateDocumentHostGeometryForSize:resolved];
        }
        if (horizontalBounceWrite) {
            [_scrollView setAlwaysBounceHorizontal:horizontalBounce];
        }

        if ([self isRepositoryWebKitAvailable]) {
            if ([LIBDiagnostics isCategoryEnabled:8]) {
                CGRect hostBounds = [_documentHostView bounds];
                LIBDiagnosticLogInternal(8, @"document-size-engine-apply",
                    @"fixedLayout=(%.2fx%.2f) webViewportFrame=(0.00,0.00 %.2fx%.2f) contentRect=(%.2f,%.2f %.2fx%.2f) asyncFlush=1",
                    (double)viewport.width, (double)viewport.height,
                    (double)hostBounds.size.width, (double)hostBounds.size.height,
                    (double)hostBounds.origin.x, (double)hostBounds.origin.y,
                    (double)hostBounds.size.width, (double)hostBounds.size.height);
            }
            BOOL interacting = _scrollingByUser || _zoomingByUser || [_scrollView isTracking] ||
                               [_scrollView isDragging] || [_scrollView isDecelerating];
            if (!interacting) {
                [_webView _setCustomFixedPositionLayoutRect:_layoutViewportRect];
            } else {
                _viewportObserverSynchronizationDeferred = YES;
            }
            [_wakWindow setExposedScrollViewRect:_documentVisibleRect];
            _pendingWebGeometryWrite = YES;
            _pendingScrollGeometryInputCount++;
            [self schedulePendingScrollGeometryUpdate];
        }

        [self synchronizeScrollGeometryForUserScroll:NO];
        [_textInteractionController documentGeometryDidChange];
    } else {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogRateLimitedInternal(1, @"document-size-skip", 0x40,
                @"requested=(%.2fx%.2f) resolved=(%.2fx%.2f) viewport=(%.2fx%.2f) reason=unchanged layoutTiles=1",
                (double)requested.width, (double)requested.height,
                (double)resolved.width, (double)resolved.height,
                (double)viewport.width, (double)viewport.height);
        }
        if ([self isRepositoryWebKitAvailable]) {
            _pendingScrollGeometryInputCount++;
            [self schedulePendingScrollGeometryUpdate];
        }
    }
}

- (void)applyPendingDocumentSizeOnMainThread:(id)unused
{
    _documentSizeApplyScheduled = NO;
    [self applyDocumentSizeOnMainThread:[NSValue valueWithCGSize:_pendingDocumentSize]];
}

- (void)schedulePendingScrollGeometryUpdate
{
    if (_scrollGeometryUpdateScheduled) {
        return;
    }
    _scrollGeometryUpdateScheduled = YES;
    [self performSelector:@selector(applyPendingScrollGeometryOnMainThread:)
               withObject:nil
               afterDelay:0.033333333333333333
                  inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];
}

- (void)applyPendingScrollGeometryOnMainThread:(id)unused
{
    if (!_scrollGeometryUpdateScheduled) {
        return;
    }
    _scrollGeometryUpdateScheduled = NO;
    if (![self isRepositoryWebKitAvailable]) {
        return;
    }

    BOOL interacting = _scrollingByUser || _zoomingByUser || [_scrollView isTracking] ||
                       [_scrollView isDragging] || [_scrollView isDecelerating];
    BOOL observersDeferred = NO;
    if (!interacting) {
        if (_viewportObserverSynchronizationDeferred) {
            [_webView _setCustomFixedPositionLayoutRect:_layoutViewportRect];
            _viewportObserverSynchronizationDeferred = NO;
        }
    } else {
        observersDeferred = _viewportObserverSynchronizationDeferred;
    }

    if (_scrollGeometryEngineFlushPending) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogRateLimitedInternal(1, @"scroll-engine-flush-coalesce", 0x0c,
                @"inputsPending=%lu reason=backend-busy uiBlocked=0",
                (unsigned long)_pendingScrollGeometryInputCount);
        }
        if (_pendingScrollGeometryInputCount != 0 || _pendingWebGeometryWrite ||
            _pendingScreenGeometryWrite || _pendingTileScaleWrite ||
            _pendingTilingDirectionWrite) {
            [self schedulePendingScrollGeometryUpdate];
        }
        return;
    }

    _scrollGeometryEngineFlushPending = YES;
    unsigned int generation = ++_scrollGeometryEngineFlushGeneration;
    unsigned int inputCount = _pendingScrollGeometryInputCount;
    _pendingScrollGeometryInputCount = 0;
    BOOL webGeometryWrite = _pendingWebGeometryWrite;
    _pendingWebGeometryWrite = NO;
    BOOL screenGeometryWrite = _pendingScreenGeometryWrite;
    _pendingScreenGeometryWrite = NO;
    BOOL tileScaleWrite = _pendingTileScaleWrite;
    _pendingTileScaleWrite = NO;
    BOOL directionWrite = _pendingTilingDirectionWrite;
    _pendingTilingDirectionWrite = NO;
    int direction = _pendingTilingDirection;
    CGSize viewport = [_scrollView bounds].size;
    CGSize fixedLayoutSize = viewport;
    CGRect contentRect = [_documentHostView bounds];
    CGFloat zoom = [_scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    UIScreen *screen = [UIScreen mainScreen];
    CGRect screenBounds = [screen bounds];
    CGRect applicationFrame = [screen applicationFrame];
    CGFloat screenScale = [screen respondsToSelector:@selector(scale)] ? [screen scale] : 1.0f;
    double enqueueTime = CACurrentMediaTime();
    _scrollGeometryEngineFlushEnqueueTime = enqueueTime;
    _scrollGeometryTerminationAttemptCount = 0;

    [self performSelector:@selector(checkScrollEngineStallWatchdogOnMainThread:)
               withObject:[NSNumber numberWithUnsignedInteger:generation]
               afterDelay:4.0
                  inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];

    LegacyIOSWebView *webView = _webView;
    LegacyIOSWAKWindow *wakWindow = _wakWindow;
    LIBRunOnRepositoryWebThread(self, ^{
        if (webGeometryWrite) {
            [webView _setFixedLayoutSize:fixedLayoutSize];
            [webView setFrame:contentRect];
            [wakWindow setContentRect:contentRect];
        }
        if (screenGeometryWrite) {
            [wakWindow setScreenSize:screenBounds.size];
            [wakWindow setAvailableScreenSize:applicationFrame.size];
            [wakWindow setScreenScale:(float)screenScale];
        }
        if (tileScaleWrite) {
            [wakWindow setCurrentTileScale:(float)zoom];
        }
        if (directionWrite) {
            [wakWindow setTilingDirection:direction];
        }
        CGRect visible = [wakWindow extendedVisibleRect];
        CGRect coverage = LIBDirectionalTileCoverageRect(visible, directionWrite, direction);
        coverage = CGRectIntersection(coverage, contentRect);
        if (CGRectIsNull(coverage) || CGRectIsEmpty(coverage)) {
            coverage = visible;
        }
        [wakWindow layoutTilesNowForRect:coverage];
        BOOL synchronized = NO;
        if (!observersDeferred) {
            synchronized = [webView _synchronizeCustomFixedPositionLayoutRect];
            [webView _viewGeometryDidChange];
        }
        [wakWindow layoutTiles];
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogRateLimitedInternal(1, @"scroll-engine-flush", 0x0c,
                @"inputs=%lu coalesced=%lu synchronized=%d viewportObserversDeferred=%d geometryWrite=%d screenWrite=%d scaleWrite=%d directionWrite=%d direction=%ld visibleCoverageNow=1 directionalGuard=%d visible=(%.2f,%.2f %.2fx%.2f) tileCoverage=(%.2f,%.2f %.2fx%.2f) reconciliationQueued=1 queueMs=%.3f elapsedMs=%.3f cadenceHz=30 uiBlocked=0",
                (unsigned long)inputCount, (unsigned long)(inputCount != 0 ? inputCount - 1 : 0),
                (int)synchronized, (int)observersDeferred, (int)webGeometryWrite,
                (int)screenGeometryWrite, (int)tileScaleWrite, (int)directionWrite,
                (long)direction, (int)directionWrite, (double)visible.origin.x,
                (double)visible.origin.y, (double)visible.size.width, (double)visible.size.height,
                (double)coverage.origin.x, (double)coverage.origin.y,
                (double)coverage.size.width, (double)coverage.size.height,
                (CACurrentMediaTime() - enqueueTime) * 1000.0,
                (CACurrentMediaTime() - enqueueTime) * 1000.0);
        }
        NSNumber *number = [[NSNumber alloc] initWithUnsignedInteger:generation];
        [self performSelectorOnMainThread:@selector(completePendingScrollGeometryOnMainThread:)
                               withObject:number
                            waitUntilDone:NO];
        [number release];
    });
}

- (void)completePendingScrollGeometryOnMainThread:(id)generationNumber
{
    unsigned int generation = (unsigned int)[generationNumber unsignedIntegerValue];
    if (generation != _scrollGeometryEngineFlushGeneration) {
        return;
    }
    _scrollGeometryEngineFlushPending = NO;
    _scrollGeometryEngineFlushEnqueueTime = 0.0;
    _scrollGeometryTerminationAttemptCount = 0;
    if (_pendingScrollGeometryInputCount != 0 || _pendingWebGeometryWrite ||
        _pendingScreenGeometryWrite || _pendingTileScaleWrite ||
        _pendingTilingDirectionWrite) {
        if (!_scrollGeometryUpdateScheduled) {
            _scrollGeometryUpdateScheduled = YES;
        } else {
            [NSObject cancelPreviousPerformRequestsWithTarget:self
                                                     selector:@selector(applyPendingScrollGeometryOnMainThread:)
                                                       object:nil];
        }
        [self applyPendingScrollGeometryOnMainThread:nil];
    }
}

- (void)checkScrollEngineStallWatchdogOnMainThread:(id)generationNumber
{
    unsigned int generation = (unsigned int)[generationNumber unsignedIntegerValue];
    if (generation != _scrollGeometryEngineFlushGeneration || !_scrollGeometryEngineFlushPending) {
        return;
    }
    double age = 0.0;
    if (_scrollGeometryEngineFlushEnqueueTime != 0.0) {
        age = CACurrentMediaTime() - _scrollGeometryEngineFlushEnqueueTime;
    }
    BOOL stalled = YES;
    if (_pendingScrollGeometryInputCount < 4 && !_scrollingByUser && !_zoomingByUser) {
        if (![_scrollView isTracking]) {
            if (![_scrollView isDragging]) {
                if (![_scrollView isDecelerating]) {
                    stalled = _longFeedProbeActive;
                }
            }
        }
    }
    if (stalled) {
        _scrollGeometryTerminationAttemptCount++;
        unsigned long long residentBytes = LIBCurrentResidentMemorySize();
        BOOL deferred = _pageActivityDeferredForMemoryPressure;
        if (!deferred) {
            deferred = [LegacyIOSWebView _shouldDeferPageActivityForLegacyIOS];
        }
        BOOL emergency = [LegacyIOSWebView _isUnderEmergencyMemoryPressureForLegacyIOS];
        BOOL interruptJavaScript = deferred && emergency;
        if (interruptJavaScript) {
            [LegacyIOSWebView _requestJavaScriptTerminationForLegacyIOS];
        }
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogInternal(1, @"scroll-engine-stall-watchdog",
                @"generation=%lu attempt=%lu ageSeconds=%.3f pendingInputs=%lu residentBytes=%llu pressureDeferred=%d emergencyPressure=%d action=%@ uiBlocked=0",
                (unsigned long)generation,
                (unsigned long)_scrollGeometryTerminationAttemptCount, age,
                (unsigned long)_pendingScrollGeometryInputCount, residentBytes,
                (int)deferred, (int)emergency,
                interruptJavaScript ? @"interrupt-javascript" : @"observe-backlog");
        }
    }
    double delay = stalled ? 3.0 : 4.0;
    [self performSelector:@selector(checkScrollEngineStallWatchdogOnMainThread:)
               withObject:generationNumber
               afterDelay:delay
                  inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];
}

- (BOOL)applyProgrammaticScrollPoint:(CGPoint)point animated:(BOOL)animated
{
    if (_scrollingByUser || _zoomingByUser) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            CGPoint offset = [_scrollView contentOffset];
            LIBDiagnosticLogRateLimitedInternal(1, @"programmatic-scroll-skip", 0x10,
                @"requested=(%.2f,%.2f) rawUIKit=(%.2f,%.2f) scrolling=%d zooming=%d reason=native-interaction",
                (double)point.x, (double)point.y, (double)offset.x, (double)offset.y,
                (int)_scrollingByUser, (int)_zoomingByUser);
        }
        return NO;
    }

    CGSize scrollBoundsSize = [_scrollView bounds].size;
    CGFloat zoom = [_scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    CGSize maximumDocument = CGSizeMake(_documentSize.width - scrollBoundsSize.width / zoom,
                                        _documentSize.height - scrollBoundsSize.height / zoom);
    if (maximumDocument.width < 0.0f) {
        maximumDocument.width = 0.0f;
    }
    if (maximumDocument.height < 0.0f) {
        maximumDocument.height = 0.0f;
    }
    CGPoint clampedDocument = CGPointMake(point.x, point.y);
    if (clampedDocument.x > maximumDocument.width) {
        clampedDocument.x = maximumDocument.width;
    }
    if (clampedDocument.x < 0.0f) {
        clampedDocument.x = 0.0f;
    }
    if (clampedDocument.y > maximumDocument.height) {
        clampedDocument.y = maximumDocument.height;
    }
    if (clampedDocument.y < 0.0f) {
        clampedDocument.y = 0.0f;
    }
    CGPoint scaledUIKit = CGPointMake(clampedDocument.x * zoom, clampedDocument.y * zoom);
    CGPoint previous = [_scrollView contentOffset];

    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogBoundedInternal(1, @"programmatic-scroll-apply", 0x100,
            @"requested=(%.2f,%.2f) clampedDocument=(%.2f,%.2f) scaledUIKit=(%.2f,%.2f) previousUIKit=(%.2f,%.2f) maximumDocument=(%.2f,%.2f) zoom=%.4f write=%d animated=%d",
            (double)point.x, (double)point.y, (double)clampedDocument.x,
            (double)clampedDocument.y, (double)scaledUIKit.x, (double)scaledUIKit.y,
            (double)previous.x, (double)previous.y, (double)maximumDocument.width,
            (double)maximumDocument.height, (double)zoom,
            (int)!CGPointEqualToPoint(previous, scaledUIKit), (int)animated);
    }

    if (!CGPointEqualToPoint(previous, scaledUIKit)) {
        if (animated) {
            [self scrollViewWillBeginDragging:_scrollView];
        }
        [_scrollView setContentOffset:scaledUIKit animated:animated];
        if (!animated) {
            [self synchronizeScrollGeometryForUserScroll:NO];
        }
    } else {
        [self synchronizeScrollGeometryForUserScroll:NO];
    }
    return YES;
}

- (void)applyProgrammaticScrollPointOnMainThread:(id)pointValue
{
    CGPoint point = [pointValue CGPointValue];
    [self applyProgrammaticScrollPoint:point animated:NO];
}

- (void)resetZoomConfigurationOnMainThread
{
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(resumePageActivityAfterScrollingOnMainThread:)
                                               object:nil];
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(restoreNormalTilingAfterScrollingOnMainThread:)
                                               object:nil];
    float previousZoom = [_scrollView zoomScale];
    _zoomingByUser = NO;
    _scrollingByUser = NO;
    _scrollReturnProbeActive = NO;
    _longFeedProbeActive = NO;
    if ([self isRepositoryWebKitAvailable]) {
        [self setFastImageScalingMode:NO];
        LegacyIOSWebView *webView = _webView;
        LegacyIOSWAKWindow *wakWindow = _wakWindow;
        LIBRunOnRepositoryWebThread(self, ^{
            if ([wakWindow tilingMode] != 4) {
                [wakWindow setTilingMode:0];
            }
            [webView _didFinishScrollingOrZooming];
        });
        [[_webView _fixedPositionContent] didFinishScrollingOrZooming];
    }
    CGFloat maximumZoom = [_scrollView minimumZoomScale];
    if (maximumZoom < 5.0f) {
        maximumZoom = 5.0f;
    }
    [_scrollView setMaximumZoomScale:maximumZoom];
    [_scrollView setMinimumZoomScale:1.0f];
    [_scrollView setMaximumZoomScale:5.0f];
    [_scrollView setBouncesZoom:NO];
    if (fabs(previousZoom - 1.0f) >= 0.0001) {
        [_scrollView setZoomScale:1.0f animated:NO];
    }
    [self updateDocumentHostGeometryForSize:_documentSize];
    _lastZoomScale = [_scrollView zoomScale];
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogBoundedInternal(1, @"zoom-configuration-reset", 0x80,
            @"previous=%.4f current=%.4f minimum=%.4f maximum=%.4f",
            (double)previousZoom, (double)[_scrollView zoomScale],
            (double)[_scrollView minimumZoomScale], (double)[_scrollView maximumZoomScale]);
    }
}

- (void)applyViewportArgumentsOnMainThread:(id)arguments
{
    id initialValue = [arguments objectForKey:@"initial-scale"];
    id minimumValue = [arguments objectForKey:@"minimum-scale"];
    id maximumValue = [arguments objectForKey:@"maximum-scale"];
    id userScalableValue = [arguments objectForKey:@"user-scalable"];

    float initial = [initialValue floatValue];
    if (isnan(initial) || initial <= 0.0f) {
        initial = 1.0f;
    }
    if (initial > 10.0f) {
        initial = 10.0f;
    }
    if (initial < 0.25f) {
        initial = 0.25f;
    }
    float declaredMinimum = [minimumValue floatValue];
    float declaredMaximum = [maximumValue floatValue];
    if (isnan(declaredMaximum) || declaredMaximum <= 0.0f) {
        declaredMaximum = 5.0f;
    }
    if (declaredMaximum < 5.0f) {
        declaredMaximum = 5.0f;
    }
    if (declaredMaximum > 10.0f) {
        declaredMaximum = 10.0f;
    }
    float maximum = declaredMaximum < 1.0f ? 1.0f : declaredMaximum;
    float clampedInitial = initial < maximum ? initial : maximum;
    float actualInitial = clampedInitial < 1.0f ? 1.0f : clampedInitial;

    BOOL userScalable = YES;
    if (userScalableValue != nil) {
        userScalable = [userScalableValue floatValue] != 0.0f;
    }
    float previousZoom = [_scrollView zoomScale];
    CGFloat maximumZoom = [_scrollView minimumZoomScale];
    if (maximumZoom < maximum) {
        maximumZoom = maximum;
    }
    [_scrollView setMaximumZoomScale:maximumZoom];
    [_scrollView setMinimumZoomScale:1.0f];
    [_scrollView setMaximumZoomScale:maximum];
    [_scrollView setBouncesZoom:NO];
    [_scrollView setZoomScale:actualInitial animated:NO];
    [self updateDocumentHostGeometryForSize:_documentSize];
    _lastZoomScale = [_scrollView zoomScale];
    [self synchronizeScrollGeometryForUserScroll:NO];
    [_textInteractionController documentGeometryDidChange];
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogBoundedInternal(1, @"viewport-arguments-apply", 0x80,
            @"previous=%.4f initial=%.4f current=%.4f minimum=%.4f maximum=%.4f declaredMinimum=%.4f declaredMaximum=%.4f userScalable=%d overridden=1",
            (double)previousZoom, (double)actualInitial, (double)[_scrollView zoomScale],
            1.0, (double)maximum, (double)declaredMinimum, (double)declaredMaximum,
            (int)userScalable);
    }
}

- (void)resetDocumentGeometryOnMainThread:(id)unused
{
    _pendingDocumentSize = CGSizeZero;
    _documentSizeApplyScheduled = NO;
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGPoint offset = [_scrollView contentOffset];
        CGSize viewport = [_scrollView bounds].size;
        LIBDiagnosticLogBoundedInternal(1, @"document-reset", 0x40,
            @"previousUIKit=(%.2f,%.2f) viewport=(%.2fx%.2f) document=(%.2fx%.2f)",
            (double)offset.x, (double)offset.y, (double)viewport.width,
            (double)viewport.height, (double)_documentSize.width,
            (double)_documentSize.height);
    }
    [self resetZoomConfigurationOnMainThread];
    [_scrollView setContentOffset:CGPointZero animated:NO];
    [self applyDocumentSizeOnMainThread:[NSValue valueWithCGSize:[_scrollView bounds].size]];
}

- (void)keyboardWillShow:(id)notification
{
    id frameValue = [[notification userInfo] objectForKey:UIKeyboardFrameEndUserInfoKey];
    if (frameValue == nil) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"keyboard-show", 0x10,
                @"ignored=missing-frame");
        }
        return;
    }
    _keyboardVisible = YES;
    _keyboardFrameInScreenCoordinates = [frameValue CGRectValue];
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        CGRect frame = _keyboardFrameInScreenCoordinates;
        LIBDiagnosticLogBoundedInternal(0x20, @"keyboard-show", 0x40,
            @"frameScreen=(%.2f,%.2f %.2fx%.2f) firstResponder=%d editableFocused=%d",
            (double)frame.origin.x, (double)frame.origin.y, (double)frame.size.width,
            (double)frame.size.height, (int)[self isFirstResponder],
            (int)_editableElementFocused);
    }
    if ([self isFirstResponder]) {
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }
}

- (void)keyboardWillHide:(id)notification
{
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        CGRect frame = _keyboardFrameInScreenCoordinates;
        LIBDiagnosticLogBoundedInternal(0x20, @"keyboard-hide", 0x40,
            @"firstResponder=%d editableFocused=%d previousFrameScreen=(%.2f,%.2f %.2fx%.2f)",
            (int)[self isFirstResponder], (int)_editableElementFocused,
            (double)frame.origin.x, (double)frame.origin.y, (double)frame.size.width,
            (double)frame.size.height);
    }
    _keyboardVisible = NO;
    _keyboardFrameInScreenCoordinates = CGRectNull;
    [self setNeedsLayout];
    [self layoutIfNeeded];
}

- (void)layoutSubviews
{
    [super layoutSubviews];

    CGRect bounds = [self bounds];
    BOOL scrollFrameWrite = !CGRectEqualToRect([_scrollView frame], bounds);
    if (scrollFrameWrite) {
        [_scrollView setFrame:bounds];
    }

    CGSize viewport = [_scrollView bounds].size;
    BOOL viewportChanged = !CGSizeEqualToSize(viewport, _lastViewportSize);
    _lastViewportSize = viewport;

    CGSize document = CGSizeMake(viewport.width > _documentSize.width ? viewport.width : _documentSize.width,
                                 viewport.height > _documentSize.height ? viewport.height : _documentSize.height);
    BOOL documentChanged = !CGSizeEqualToSize(document, _documentSize);

    CGFloat zoom = [_scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    CGSize scaled = CGSizeMake(document.width * zoom, document.height * zoom);
    BOOL documentBoundsWrite = NO;
    BOOL contentSizeWrite = NO;
    if (documentChanged) {
        CGRect documentBounds = CGRectMake(0.0f, 0.0f, document.width, document.height);
        documentBoundsWrite = !CGRectEqualToRect([_documentHostView bounds], documentBounds);
        contentSizeWrite = !CGSizeEqualToSize([_scrollView contentSize], scaled);
    }
    if (documentChanged) {
        _documentSize = document;
        if (documentBoundsWrite || contentSizeWrite) {
            [self updateDocumentHostGeometryForSize:document];
        }
    }

    BOOL horizontalBounce = viewport.width < _documentSize.width * zoom;
    BOOL horizontalBounceWrite = (BOOL)[_scrollView alwaysBounceHorizontal] != horizontalBounce;
    if (horizontalBounceWrite) {
        [_scrollView setAlwaysBounceHorizontal:horizontalBounce];
    }

    CGRect visible = [self documentVisibleRectConsideringKeyboard];
    BOOL visibleChanged = !CGRectEqualToRect(visible, _documentVisibleRect);
    _documentVisibleRect = visible;
    _layoutViewportRect = [self layoutViewportRectForVisibleRect:visible];

    BOOL geometryChanged = scrollFrameWrite || viewportChanged || documentChanged || visibleChanged;
    if (!geometryChanged) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogRateLimitedInternal(1, @"layout-skip", 0x40,
                @"viewport=(%.2fx%.2f) document=(%.2fx%.2f) reason=all-geometry-unchanged",
                (double)viewport.width, (double)viewport.height,
                (double)_documentSize.width, (double)_documentSize.height);
        }
    } else if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogInternal(1, @"layout-apply",
            @"bounds=(%.2f,%.2f %.2fx%.2f) viewport=(%.2fx%.2f) document=(%.2fx%.2f) visible=(%.2f,%.2f %.2fx%.2f) zoom=%.4f scrollFrameWrite=%d viewportChanged=%d documentChanged=%d documentBoundsWrite=%d contentSizeWrite=%d horizontalBounceWrite=%d visibleChanged=%d",
            (double)bounds.origin.x, (double)bounds.origin.y, (double)bounds.size.width,
            (double)bounds.size.height, (double)viewport.width, (double)viewport.height,
            (double)_documentSize.width, (double)_documentSize.height,
            (double)visible.origin.x, (double)visible.origin.y, (double)visible.size.width,
            (double)visible.size.height, (double)zoom, (int)scrollFrameWrite,
            (int)viewportChanged, (int)documentChanged, (int)documentBoundsWrite,
            (int)contentSizeWrite, (int)horizontalBounceWrite, (int)visibleChanged);
    }

    BOOL engineGeometryWrite = scrollFrameWrite || viewportChanged || documentChanged;
    if ([self isRepositoryWebKitAvailable] && (engineGeometryWrite || visibleChanged)) {
        if ([LIBDiagnostics isCategoryEnabled:8]) {
            CGRect hostBounds = [_documentHostView bounds];
            CGRect exposed = _documentVisibleRect;
            LIBDiagnosticLogInternal(8, @"layout-engine-apply",
                @"webGeometryWrite=%d exposedRectWrite=%d fixedPositionRectWrite=1 layoutTiles=1 fixedLayout=(%.2fx%.2f) documentBounds=(%.2f,%.2f %.2fx%.2f) exposed=(%.2f,%.2f %.2fx%.2f)",
                (int)engineGeometryWrite, (int)(visibleChanged || engineGeometryWrite),
                (double)viewport.width, (double)viewport.height,
                (double)hostBounds.origin.x, (double)hostBounds.origin.y,
                (double)hostBounds.size.width, (double)hostBounds.size.height,
                (double)exposed.origin.x, (double)exposed.origin.y,
                (double)exposed.size.width, (double)exposed.size.height);
        }
        if (visibleChanged) {
            if ([LIBDiagnostics isCategoryEnabled:8]) {
                LIBDiagnosticLogRateLimitedInternal(8, @"layout-fixed-position-sync", 0x0c,
                    @"visible=(%.2f,%.2f %.2fx%.2f) source=layout-before-scroll-callback",
                    (double)_documentVisibleRect.origin.x, (double)_documentVisibleRect.origin.y,
                    (double)_documentVisibleRect.size.width, (double)_documentVisibleRect.size.height);
            }
            [[_webView _fixedPositionContent] scrollOrZoomChanged:_layoutViewportRect];
        }
        BOOL interacting = _scrollingByUser || _zoomingByUser || [_scrollView isTracking] ||
                           [_scrollView isDragging] || [_scrollView isDecelerating];
        if (!interacting) {
            [_webView _setCustomFixedPositionLayoutRect:_layoutViewportRect];
        } else {
            _viewportObserverSynchronizationDeferred = YES;
        }
        [_wakWindow setExposedScrollViewRect:_documentVisibleRect];
        _pendingWebGeometryWrite = _pendingWebGeometryWrite || engineGeometryWrite;
        _pendingScreenGeometryWrite = _pendingScreenGeometryWrite || viewportChanged;
        _pendingScrollGeometryInputCount++;
        [self schedulePendingScrollGeometryUpdate];
    }

    if (geometryChanged) {
        [_textInteractionController documentGeometryDidChange];
    }
}

- (void)synchronizeScrollGeometryForUserScroll:(BOOL)userScroll
{
    CGPoint offset = [_scrollView contentOffset];
    BOOL offsetChanged = !CGPointEqualToPoint(offset, _lastScrollOffset);
    CGFloat zoom = [_scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    BOOL scaleChanged = fabs(zoom - _lastZoomScale) >= 0.0001;

    CGRect previousVisible = _documentVisibleRect;
    CGRect visible = [self documentVisibleRectConsideringKeyboard];
    BOOL visibleChanged = !CGRectEqualToRect(visible, previousVisible);
    BOOL originChanged = !CGPointEqualToPoint(visible.origin, previousVisible.origin);
    _documentVisibleRect = visible;
    _layoutViewportRect = [self layoutViewportRectForVisibleRect:visible];

    CGPoint rawDocument = CGPointMake(offset.x / zoom, offset.y / zoom);
    BOOL rubberBanding = !CGPointEqualToPoint(rawDocument, visible.origin);

    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogRateLimitedInternal(1, rubberBanding ? @"scroll-rubber-band" : @"scroll-position",
            rubberBanding ? 4 : 0x0c,
            @"rawUIKit=(%.2f,%.2f) rawDocument=(%.2f,%.2f) clampedWebCore=(%.2f,%.2f) visibleSize=(%.2fx%.2f) previousUIKit=(%.2f,%.2f) zoom=%.4f offsetChanged=%d visibleChanged=%d originChanged=%d scaleChanged=%d user=%d dragging=%d decelerating=%d zooming=%d tracking=%d",
            (double)offset.x, (double)offset.y, (double)rawDocument.x, (double)rawDocument.y,
            (double)visible.origin.x, (double)visible.origin.y, (double)visible.size.width,
            (double)visible.size.height, (double)_lastScrollOffset.x, (double)_lastScrollOffset.y,
            (double)zoom, (int)offsetChanged, (int)visibleChanged, (int)originChanged,
            (int)scaleChanged, (int)userScroll, (int)[_scrollView isDragging],
            (int)[_scrollView isDecelerating], (int)_zoomingByUser,
            (int)[_scrollView isTracking]);
    }

    if ([self isRepositoryWebKitAvailable] && (visibleChanged || scaleChanged)) {
        CGPoint logicalDelta = CGPointMake(visible.origin.x - previousVisible.origin.x,
                                           visible.origin.y - previousVisible.origin.y);
        if ([LIBDiagnostics isCategoryEnabled:8]) {
            LIBDiagnosticLogRateLimitedInternal(8, @"scroll-engine-apply", 0x0c,
                @"exposed=(%.2f,%.2f %.2fx%.2f) logicalDelta=(%.2f,%.2f) zoom=%.4f offsetChanged=%d originChanged=%d scaleChanged=%d user=%d layoutTiles=1 fixedPositionUpdate=1",
                (double)_documentVisibleRect.origin.x, (double)_documentVisibleRect.origin.y,
                (double)_documentVisibleRect.size.width, (double)_documentVisibleRect.size.height,
                (double)logicalDelta.x, (double)logicalDelta.y, (double)zoom,
                (int)offsetChanged, (int)originChanged, (int)scaleChanged, (int)userScroll);
        }
        if (fabs(logicalDelta.y) < fabs(logicalDelta.x) || logicalDelta.y == 0.0) {
            if (logicalDelta.x != 0.0) {
                _pendingTilingDirection = logicalDelta.x <= 0.0 ? 2 : 3;
                _pendingTilingDirectionWrite = YES;
            }
        } else {
            _pendingTilingDirection = logicalDelta.y > 0.0 ? 1 : 0;
            _pendingTilingDirectionWrite = YES;
        }
        if (scaleChanged) {
            _pendingTileScaleWrite = YES;
        }
        [_wakWindow setExposedScrollViewRect:_documentVisibleRect];
        [[_webView _fixedPositionContent] scrollOrZoomChanged:_layoutViewportRect];

        if (visibleChanged || scaleChanged) {
            BOOL deferObservers = userScroll || _scrollingByUser || _zoomingByUser ||
                                  [_scrollView isTracking] || [_scrollView isDragging] ||
                                  [_scrollView isDecelerating];
            if (deferObservers) {
                _viewportObserverSynchronizationDeferred = YES;
            } else {
                [_webView _setCustomFixedPositionLayoutRect:_layoutViewportRect];
            }
            _pendingScrollGeometryInputCount++;
            BOOL stillInteracting = userScroll || _scrollingByUser || _zoomingByUser ||
                                    [_scrollView isDragging] || [_scrollView isDecelerating];
            if (stillInteracting) {
                [self schedulePendingScrollGeometryUpdate];
            } else {
                if (!_scrollGeometryUpdateScheduled) {
                    _scrollGeometryUpdateScheduled = YES;
                } else {
                    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                                             selector:@selector(applyPendingScrollGeometryOnMainThread:)
                                                               object:nil];
                }
                [self applyPendingScrollGeometryOnMainThread:nil];
            }
        }
    }

    _lastScrollOffset = offset;
    _lastZoomScale = zoom;
    if (visibleChanged) {
        [_textInteractionController documentDidScrollToVisibleRect:_documentVisibleRect];
    }
}

- (BOOL)isNativeOverflowScrollView:(id)view
{
    Class scrollClass = LIBNativeOverflowScrollViewClass();
    if (view == _scrollView || scrollClass == Nil) {
        return NO;
    }
    return [view isKindOfClass:scrollClass];
}

- (void)synchronizeNativeOverflowScrollView:(id)view userScroll:(BOOL)userScroll
{
    if (![self isNativeOverflowScrollView:view] || ![self isRepositoryWebKitAvailable]) {
        return;
    }
    id node = [(id<LIBNativeOverflowScrollViewAccess>)view node];
    if (node == nil) {
        return;
    }
    CGPoint offset = [view contentOffset];
    id layer = [view layer];
    [[_webView _fixedPositionContent] overflowScrollPositionForLayer:layer changedTo:offset];
    NSValue *key = [NSValue valueWithPointer:view];
    NSDictionary *update = [NSDictionary dictionaryWithObjectsAndKeys:
        node, @"node",
        [NSValue valueWithCGPoint:offset], @"offset",
        [NSNumber numberWithBool:userScroll], @"userScroll", nil];
    [_pendingNativeOverflowScrollUpdates setObject:update forKey:key];
    if (![_nativeOverflowScrollUpdatesInFlight containsObject:key]) {
        [self dispatchPendingNativeOverflowScrollUpdateForKey:key];
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogRateLimitedInternal(1, @"native-overflow-update", 8,
            @"view=%p layer=%p node=%p offset=(%.2f,%.2f) user=%d dragging=%d decelerating=%d async=1 uiBlocked=0",
            view, layer, node, (double)offset.x, (double)offset.y, (int)userScroll,
            (int)[view isDragging], (int)[view isDecelerating]);
    }
}

- (void)dispatchPendingNativeOverflowScrollUpdateForKey:(id)key
{
    NSDictionary *update = [[_pendingNativeOverflowScrollUpdates objectForKey:key] retain];
    if (update == nil) {
        return;
    }
    [_pendingNativeOverflowScrollUpdates removeObjectForKey:key];
    [_nativeOverflowScrollUpdatesInFlight addObject:key];
    unsigned int generation = _nativeOverflowScrollUpdateGeneration;
    id node = [update objectForKey:@"node"];
    CGPoint offset = [[update objectForKey:@"offset"] CGPointValue];
    BOOL userScroll = [[update objectForKey:@"userScroll"] boolValue];
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        [webView _overflowScrollPositionChangedTo:offset forNode:node isUserScroll:userScroll];
        NSDictionary *result = [NSDictionary dictionaryWithObjectsAndKeys:
            key, @"key",
            [NSNumber numberWithUnsignedInteger:generation], @"generation", nil];
        [self performSelectorOnMainThread:@selector(completeNativeOverflowScrollUpdateOnMainThread:)
                               withObject:result
                            waitUntilDone:NO];
    });
    [update release];
}

- (void)completeNativeOverflowScrollUpdateOnMainThread:(id)result
{
    unsigned int generation = (unsigned int)[[result objectForKey:@"generation"] unsignedIntegerValue];
    if (generation != _nativeOverflowScrollUpdateGeneration) {
        return;
    }
    id key = [result objectForKey:@"key"];
    [_nativeOverflowScrollUpdatesInFlight removeObject:key];
    if ([_pendingNativeOverflowScrollUpdates objectForKey:key] != nil) {
        [self dispatchPendingNativeOverflowScrollUpdateForKey:key];
    }
}

- (void)finishNativeOverflowScrollViewInteraction:(id)view
{
    if (![self isNativeOverflowScrollView:view]) {
        return;
    }
    [self synchronizeNativeOverflowScrollView:view userScroll:NO];
    [_nativeOverflowScrollViewsInInteraction removeObject:view];
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGPoint offset = [view contentOffset];
        LIBDiagnosticLogBoundedInternal(1, @"native-overflow-end", 0x100,
            @"view=%p node=%p offset=(%.2f,%.2f)", view, [(id<LIBNativeOverflowScrollViewAccess>)view node],
            (double)offset.x, (double)offset.y);
    }
}

- (id)viewForZoomingInScrollView:(id)scrollView
{
    if (scrollView == _scrollView && [self isRepositoryWebKitAvailable]) {
        return _documentHostView;
    }
    return nil;
}

- (void)scrollViewWillBeginZooming:(id)scrollView withView:(id)view
{
    if (scrollView != _scrollView || view != _documentHostView) {
        return;
    }
    if ([scrollView maximumZoomScale] - [scrollView minimumZoomScale] < 0.0001) {
        LIBScrollInvariantZoomClamped++;
    }
    [scrollView setBouncesZoom:([scrollView minimumZoomScale] + 0.0001 < [scrollView zoomScale])];
    _tapCandidate = nil;
    _touchIsDragging = NO;
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(resumePageActivityAfterScrollingOnMainThread:)
                                               object:nil];
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(restoreNormalTilingAfterScrollingOnMainThread:)
                                               object:nil];
    _scrollTilingModeActive = YES;
    _zoomingByUser = YES;
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGPoint offset = [scrollView contentOffset];
        CGSize contentSize = [scrollView contentSize];
        CGRect zoomViewFrame = [_documentHostView frame];
        CGPoint anchorPoint = [[_documentHostView layer] anchorPoint];
        LIBDiagnosticLogInternal(1, @"zoom-begin",
            @"scale=%.4f minimum=%.4f maximum=%.4f rawUIKit=(%.2f,%.2f) contentSize=(%.2fx%.2f) zoomViewFrame=(%.2f,%.2f %.2fx%.2f) anchorPoint=(%.2f,%.2f) bouncesZoom=%d scrolling=%d",
            (double)[scrollView zoomScale], (double)[scrollView minimumZoomScale],
            (double)[scrollView maximumZoomScale], (double)offset.x, (double)offset.y,
            (double)contentSize.width, (double)contentSize.height, (double)zoomViewFrame.origin.x,
            (double)zoomViewFrame.origin.y, (double)zoomViewFrame.size.width,
            (double)zoomViewFrame.size.height, (double)anchorPoint.x, (double)anchorPoint.y,
            (int)[scrollView bouncesZoom], (int)_scrollingByUser);
    }
    if ([self isRepositoryWebKitAvailable]) {
        LegacyIOSWebView *webView = _webView;
        LegacyIOSWAKWindow *wakWindow = _wakWindow;
        LIBRunOnRepositoryWebThread(self, ^{
            [webView _willStartScrollingOrZooming];
            if ([wakWindow tilingMode] != 4) {
                [wakWindow setTilingMode:3];
            }
        });
    }
    [self setFastImageScalingMode:YES];
    [_textInteractionController documentGeometryDidChange];
}

- (void)scrollViewDidZoom:(id)scrollView
{
    if (scrollView != _scrollView) {
        return;
    }
    CGFloat zoom = [scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    if (![scrollView bouncesZoom] && [scrollView minimumZoomScale] + 0.0001 < [scrollView zoomScale]) {
        [scrollView setBouncesZoom:YES];
    }
    CGSize expected = CGSizeMake(_documentSize.width * zoom, _documentSize.height * zoom);
    BOOL horizontalBounce = expected.width < [scrollView bounds].size.width;
    if ((BOOL)[scrollView alwaysBounceHorizontal] != horizontalBounce) {
        [scrollView setAlwaysBounceHorizontal:horizontalBounce];
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGSize contentSize = [scrollView contentSize];
        CGPoint offset = [scrollView contentOffset];
        LIBDiagnosticLogRateLimitedInternal(1, @"zoom-change", 4,
            @"scale=%.4f previous=%.4f contentSize=(%.2fx%.2f) expected=(%.2fx%.2f) rawUIKit=(%.2f,%.2f) user=%d",
            (double)zoom, (double)_lastZoomScale, (double)contentSize.width,
            (double)contentSize.height, (double)expected.width, (double)expected.height,
            (double)offset.x, (double)offset.y, (int)_zoomingByUser);
    }
    BOOL user = _zoomingByUser || _scrollingByUser;
    [self synchronizeScrollGeometryForUserScroll:user];
}

- (void)scrollViewDidEndZooming:(id)scrollView withView:(id)view atScale:(CGFloat)scale{
    if (scrollView != _scrollView || view != _documentHostView) {
        return;
    }
    CGSize documentBounds = [_documentHostView bounds].size;
    CGFloat zoom = scale < 0.25f ? 0.25f : scale;
    [_documentHostView setCenter:CGPointMake(documentBounds.width * zoom * 0.5f,
                                             documentBounds.height * zoom * 0.5f)];
    [self synchronizeScrollGeometryForUserScroll:YES];

    if ([self isRepositoryWebKitAvailable]) {
        LegacyIOSWAKWindow *wakWindow = _wakWindow;
        LIBRunOnRepositoryWebThread(self, ^{
            [wakWindow setCurrentTileScale:(float)zoom];
            [wakWindow removeForegroundTiles];
            [wakWindow layoutTilesNow];
        });
        [_wakWindow setExposedScrollViewRect:_documentVisibleRect];
        if ([LIBDiagnostics isCategoryEnabled:8]) {
            LIBDiagnosticLogInternal(8, @"zoom-end-visible-raster",
                @"scale=%.4f exposed=(%.2f,%.2f %.2fx%.2f) foregroundTilesReset=1 layoutTilesNow=1 async=1",
                (double)scale, (double)_documentVisibleRect.origin.x,
                (double)_documentVisibleRect.origin.y,
                (double)_documentVisibleRect.size.width,
                (double)_documentVisibleRect.size.height);
        }
    }

    _zoomingByUser = NO;
    if (_scrollingByUser && ![_scrollView isDragging] && ![_scrollView isDecelerating]) {
        _scrollingByUser = NO;
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGSize contentSize = [_scrollView contentSize];
        CGPoint offset = [_scrollView contentOffset];
        CGRect zoomViewFrame = [_documentHostView frame];
        CGRect visible = _documentVisibleRect;
        LIBDiagnosticLogInternal(1, @"zoom-end",
            @"delegateScale=%.4f current=%.4f rawUIKit=(%.2f,%.2f) contentSize=(%.2fx%.2f) zoomViewFrame=(%.2f,%.2f %.2fx%.2f) visible=(%.2f,%.2f %.2fx%.2f) geometryDeferred=%d scrolling=%d decelerating=%d",
            (double)scale, (double)[_scrollView zoomScale], (double)offset.x, (double)offset.y,
            (double)contentSize.width, (double)contentSize.height,
            (double)zoomViewFrame.origin.x, (double)zoomViewFrame.origin.y,
            (double)zoomViewFrame.size.width, (double)zoomViewFrame.size.height,
            (double)visible.origin.x, (double)visible.origin.y, (double)visible.size.width,
            (double)visible.size.height, (int)_documentGeometryWriteDeferredForZoom,
            (int)_scrollingByUser, (int)[_scrollView isDecelerating]);
    }
    if (_scrollingByUser && [self isRepositoryWebKitAvailable]) {
        LegacyIOSWAKWindow *wakWindow = _wakWindow;
        LIBRunOnRepositoryWebThread(self, ^{
            if ([wakWindow tilingMode] != 4) {
                [wakWindow setTilingMode:2];
            }
        });
    }
    if (!_scrollingByUser) {
        [self finishScrollingInteraction];
    }
    [_textInteractionController documentGeometryDidChange];
}

- (void)scrollViewWillBeginDragging:(id)scrollView
{
    if ([self isNativeOverflowScrollView:scrollView]) {
        [_nativeOverflowScrollViewsInInteraction addObject:scrollView];
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            CGPoint offset = [scrollView contentOffset];
            CGSize contentSize = [scrollView contentSize];
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-begin", 0x100,
                @"view=%p node=%p offset=(%.2f,%.2f) contentSize=(%.2fx%.2f)",
                scrollView, [(id<LIBNativeOverflowScrollViewAccess>)scrollView node], (double)offset.x, (double)offset.y,
                (double)contentSize.width, (double)contentSize.height);
        }
        return;
    }
    if (scrollView != _scrollView) {
        return;
    }

    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(resumePageActivityAfterScrollingOnMainThread:)
                                               object:nil];
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(restoreNormalTilingAfterScrollingOnMainThread:)
                                               object:nil];
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGPoint offset = [scrollView contentOffset];
        LIBDiagnosticLogInternal(1, @"drag-begin",
            @"rawUIKit=(%.2f,%.2f) velocityTracking=%d decelerating=%d bounces=%d verticalBounce=%d horizontalBounce=%d",
            (double)offset.x, (double)offset.y, (int)[scrollView isTracking],
            (int)[scrollView isDecelerating], (int)[scrollView bounces],
            (int)[scrollView alwaysBounceVertical], (int)[scrollView alwaysBounceHorizontal]);
    }
    _scrollingByUser = YES;
    _lastScrollOffset = [scrollView contentOffset];

    if ([self isRepositoryWebKitAvailable] && !_zoomingByUser) {
        BOOL wasInactive = !_scrollTilingModeActive;
        _scrollTilingModeActive = YES;
        LegacyIOSWebView *webView = _webView;
        LegacyIOSWAKWindow *wakWindow = _wakWindow;
        LIBRunOnRepositoryWebThread(self, ^{
            [webView _willStartScrollingOrZooming];
            [[webView mainFrame] _userScrolled];
            if (wasInactive && [wakWindow tilingMode] != 4) {
                [wakWindow setTilingMode:2];
            }
        });
    }
    [self setFastImageScalingMode:YES];
}

- (void)scrollViewDidScroll:(id)scrollView
{
    if ([self isNativeOverflowScrollView:scrollView]) {
        BOOL interacting = [_nativeOverflowScrollViewsInInteraction containsObject:scrollView] ||
                           [scrollView isTracking] || [scrollView isDragging] ||
                           [scrollView isDecelerating];
        [self synchronizeNativeOverflowScrollView:scrollView userScroll:interacting];
        return;
    }
    if (scrollView != _scrollView) {
        return;
    }

    CGPoint offset = [scrollView contentOffset];
    CGSize contentSize = [scrollView contentSize];
    CGSize boundsSize = [scrollView bounds].size;
    if (contentSize.height <= boundsSize.height + 0.5f && fabs(offset.y) >= 0.5f) {
        if (![scrollView isTracking] && ![scrollView isDragging]) {
            LIBScrollInvariantOffsetClampLag++;
        } else {
            LIBScrollInvariants++;
            if (LIBScrollInvariantWorstBounceOverscroll < fabs(offset.y)) {
                LIBScrollInvariantWorstBounceOverscroll = fabs(offset.y);
            }
        }
    }

    double startTime = 0.0;
    if ([LIBDiagnostics isCategoryEnabled:0x100]) {
        startTime = CACurrentMediaTime();
    }
    BOOL user = _scrollingByUser || _zoomingByUser;
    [self synchronizeScrollGeometryForUserScroll:user];
    LIBDiagnosticRecordMainScrollDuration(startTime);
}

- (void)scrollViewDidEndDragging:(id)scrollView willDecelerate:(BOOL)decelerate
{
    if ([self isNativeOverflowScrollView:scrollView]) {
        if (!decelerate) {
            [self finishNativeOverflowScrollViewInteraction:scrollView];
        }
        return;
    }
    if (scrollView != _scrollView) {
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGPoint offset = [scrollView contentOffset];
        CGRect visible = [self documentVisibleRectConsideringKeyboard];
        CGFloat zoom = [scrollView zoomScale];
        if (zoom < 0.25f) {
            zoom = 0.25f;
        }
        CGPoint rawDocument = CGPointMake(offset.x / zoom, offset.y / zoom);
        BOOL rubberBanding = !CGPointEqualToPoint(rawDocument, visible.origin);
        LIBDiagnosticLogInternal(1, @"drag-end",
            @"rawUIKit=(%.2f,%.2f) rawDocument=(%.2f,%.2f) clampedWebCore=(%.2f,%.2f) zoom=%.4f decelerate=%d rubberBanding=%d",
            (double)offset.x, (double)offset.y, (double)rawDocument.x, (double)rawDocument.y,
            (double)visible.origin.x, (double)visible.origin.y, (double)zoom,
            (int)decelerate, (int)rubberBanding);
    }
    if (!decelerate) {
        _scrollingByUser = NO;
        if (!_zoomingByUser) {
            [self finishScrollingInteraction];
        }
    }
}

- (void)scrollViewWillBeginDecelerating:(id)scrollView
{
    if ([self isNativeOverflowScrollView:scrollView]) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            CGPoint offset = [scrollView contentOffset];
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-deceleration-begin", 0x100,
                @"view=%p node=%p offset=(%.2f,%.2f)", scrollView, [(id<LIBNativeOverflowScrollViewAccess>)scrollView node],
                (double)offset.x, (double)offset.y);
        }
        return;
    }
    if (scrollView != _scrollView || ![LIBDiagnostics isCategoryEnabled:1]) {
        return;
    }
    CGPoint offset = [scrollView contentOffset];
    CGRect visible = [self documentVisibleRectConsideringKeyboard];
    CGFloat zoom = [scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    CGPoint rawDocument = CGPointMake(offset.x / zoom, offset.y / zoom);
    LIBDiagnosticLogInternal(1, @"deceleration-begin",
        @"rawUIKit=(%.2f,%.2f) rawDocument=(%.2f,%.2f) clampedWebCore=(%.2f,%.2f) zoom=%.4f rubberBanding=%d",
        (double)offset.x, (double)offset.y, (double)rawDocument.x, (double)rawDocument.y,
        (double)visible.origin.x, (double)visible.origin.y, (double)zoom,
        (int)!CGPointEqualToPoint(rawDocument, visible.origin));
}

- (void)scrollViewDidEndDecelerating:(id)scrollView
{
    if ([self isNativeOverflowScrollView:scrollView]) {
        [self finishNativeOverflowScrollViewInteraction:scrollView];
        return;
    }
    if (scrollView != _scrollView) {
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGPoint offset = [scrollView contentOffset];
        CGRect visible = [self documentVisibleRectConsideringKeyboard];
        CGFloat zoom = [scrollView zoomScale];
        if (zoom < 0.25f) {
            zoom = 0.25f;
        }
        CGPoint rawDocument = CGPointMake(offset.x / zoom, offset.y / zoom);
        LIBDiagnosticLogInternal(1, @"deceleration-end",
            @"rawUIKit=(%.2f,%.2f) rawDocument=(%.2f,%.2f) clampedWebCore=(%.2f,%.2f) zoom=%.4f rubberBanding=%d",
            (double)offset.x, (double)offset.y, (double)rawDocument.x, (double)rawDocument.y,
            (double)visible.origin.x, (double)visible.origin.y, (double)zoom,
            (int)!CGPointEqualToPoint(rawDocument, visible.origin));
    }
    _scrollingByUser = NO;
    if (!_zoomingByUser) {
        [self finishScrollingInteraction];
    }
}

- (void)scrollViewDidEndScrollingAnimation:(id)scrollView
{
    if ([self isNativeOverflowScrollView:scrollView]) {
        [self finishNativeOverflowScrollViewInteraction:scrollView];
        return;
    }
    if (scrollView != _scrollView) {
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGPoint offset = [scrollView contentOffset];
        LIBDiagnosticLogBoundedInternal(1, @"scroll-animation-end", 0x40,
            @"rawUIKit=(%.2f,%.2f)", (double)offset.x, (double)offset.y);
    }
    _scrollingByUser = NO;
    [self synchronizeScrollGeometryForUserScroll:NO];
    if (!_zoomingByUser) {
        [self finishScrollingInteraction];
    }
}

- (void)finishScrollingInteraction
{
    if (_scrollingByUser || _zoomingByUser) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogRateLimitedInternal(1, @"interaction-finish-skip", 0x10,
                @"scrolling=%d zooming=%d dragging=%d decelerating=%d",
                (int)_scrollingByUser, (int)_zoomingByUser, (int)[_scrollView isDragging],
                (int)[_scrollView isDecelerating]);
        }
        return;
    }

    LIBReportScrollInvariants(@"interaction-finish");

    if (_documentGeometryWriteDeferredForZoom) {
        _documentGeometryWriteDeferredForZoom = NO;
        [self updateDocumentHostGeometryForSize:_documentSize];
    }

    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGPoint offset = [_scrollView contentOffset];
        CGRect visible = [self documentVisibleRectConsideringKeyboard];
        CGFloat zoom = [_scrollView zoomScale];
        if (zoom < 0.25f) {
            zoom = 0.25f;
        }
        CGPoint rawDocument = CGPointMake(offset.x / zoom, offset.y / zoom);
        LIBDiagnosticLogInternal(1, @"interaction-finish",
            @"rawUIKit=(%.2f,%.2f) clampedWebCore=(%.2f,%.2f) rubberBanding=%d wasUser=%d dragging=%d decelerating=%d",
            (double)offset.x, (double)offset.y, (double)visible.origin.x,
            (double)visible.origin.y, (int)!CGPointEqualToPoint(rawDocument, visible.origin),
            (int)_scrollingByUser, (int)[_scrollView isDragging],
            (int)[_scrollView isDecelerating]);
    }

    if (![self isRepositoryWebKitAvailable]) {
        return;
    }

    if (_viewportObserverSynchronizationDeferred) {
        _pendingScrollGeometryInputCount++;
        if (!_scrollGeometryUpdateScheduled) {
            _scrollGeometryUpdateScheduled = YES;
        }
    }
    if (_scrollGeometryUpdateScheduled) {
        [NSObject cancelPreviousPerformRequestsWithTarget:self
                                                 selector:@selector(applyPendingScrollGeometryOnMainThread:)
                                                   object:nil];
        [self applyPendingScrollGeometryOnMainThread:nil];
    }

    CGFloat zoom = [_scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    CGRect scrollBounds = [_scrollView bounds];
    CGFloat maximumOffset = _documentSize.height * zoom - scrollBounds.size.height;
    if (maximumOffset < 0.0f) {
        maximumOffset = 0.0f;
    }
    CGFloat remaining = maximumOffset - [_scrollView contentOffset].y;
    if (remaining < 0.0f) {
        remaining = 0.0f;
    }
    double now = CACurrentMediaTime();
    BOOL graceActive = now < _pageActivityDeferralGraceDeadline;
    BOOL shouldDefer = [LegacyIOSWebView _shouldDeferPageActivityForLegacyIOS];
    BOOL nearEnd = remaining <= scrollBounds.size.height * 8.0;
    if (!_loading && nearEnd && shouldDefer && !graceActive) {
        [self beginPageActivityDeferralGracePeriod:15.0];
        [self updatePageActivityDeferralForMemoryPressure];
        if ([LIBDiagnostics isCategoryEnabled:0x10]) {
            LIBDiagnosticLogInternal(0x10, @"page-activity-near-end-grace",
                @"remainingUIKit=%.2f viewportHeight=%.2f distanceViewports=%.1f durationSeconds=%.1f pressureRequested=1 graceExtended=0",
                (double)remaining, (double)scrollBounds.size.height,
                (double)(remaining / scrollBounds.size.height), 15.0);
        }
    }
    if ([LIBDiagnostics isCategoryEnabled:8]) {
        LIBDiagnosticLogInternal(8, @"interaction-finish",
            @"nextTilingMode=%d tilingModeDeferred=1 fixedPositionFinish=1 pageActivityResumeDelayMs=%.0f qualityRestoreDelayMs=%.0f async=1 uiBlocked=0",
            0, 100.0, 350.0);
    }

    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(resumePageActivityAfterScrollingOnMainThread:)
                                               object:nil];
    [self performSelector:@selector(resumePageActivityAfterScrollingOnMainThread:)
               withObject:nil
               afterDelay:0.1
                  inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(restoreNormalTilingAfterScrollingOnMainThread:)
                                               object:nil];
    [self performSelector:@selector(restoreNormalTilingAfterScrollingOnMainThread:)
               withObject:nil
               afterDelay:0.35
                  inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(disableFastImageScalingAfterScrollingOnMainThread:)
                                               object:nil];
    [self performSelector:@selector(disableFastImageScalingAfterScrollingOnMainThread:)
               withObject:nil
               afterDelay:0.35
                  inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];

    [[_webView _fixedPositionContent] didFinishScrollingOrZooming];
    [_textInteractionController documentGeometryDidChange];
}

- (void)resumePageActivityAfterScrollingOnMainThread:(id)unused
{
    if (_scrollingByUser || _zoomingByUser || [_scrollView isTracking] ||
        [_scrollView isDragging] || [_scrollView isDecelerating] ||
        ![self isRepositoryWebKitAvailable]) {
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogRateLimitedInternal(1, @"page-activity-resume", 0x10,
            @"idleDelayMs=%.0f restoreTilingMode=0 async=1 uiBlocked=0", 100.0);
    }
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        [webView _didFinishScrollingOrZooming];
    });
}

- (void)restoreNormalTilingAfterScrollingOnMainThread:(id)unused
{
    if (_scrollingByUser || _zoomingByUser || [_scrollView isTracking] ||
        [_scrollView isDragging] || [_scrollView isDecelerating] ||
        ![self isRepositoryWebKitAvailable]) {
        return;
    }
    _scrollTilingModeActive = NO;
    if ([LIBDiagnostics isCategoryEnabled:8]) {
        LIBDiagnosticLogRateLimitedInternal(8, @"tiling-quality-restore", 0x10,
            @"idleDelayMs=%.0f restoreTilingMode=%d async=1 uiBlocked=0", 350.0, 0);
    }
    LegacyIOSWAKWindow *wakWindow = _wakWindow;
    LIBRunOnRepositoryWebThread(self, ^{
        if ([wakWindow tilingMode] != 4) {
            [wakWindow setTilingMode:0];
        }
    });
}

- (void)setFastImageScalingMode:(BOOL)fastScaling
{
    if (![self isRepositoryWebKitAvailable]) {
        return;
    }
    if (fastScaling) {
        [NSObject cancelPreviousPerformRequestsWithTarget:self
                                                 selector:@selector(disableFastImageScalingAfterScrollingOnMainThread:)
                                                   object:nil];
    }
    _desiredFastImageScalingMode = fastScaling;
    if (_fastImageScalingModeUpdateInFlight) {
        return;
    }
    _fastImageScalingModeUpdateInFlight = YES;
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        BOOL previous = [webView _inFastImageScalingMode];
        if (previous != fastScaling) {
            [webView _setUseFastImageScalingMode:fastScaling];
            if ([LIBDiagnostics isCategoryEnabled:1]) {
                LIBDiagnosticLogBoundedInternal(1, @"fast-image-scaling", 0x80,
                    @"previous=%d current=%d uiBlocked=0", (int)previous, (int)fastScaling);
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [self completeFastImageScalingModeUpdateOnMainThread:fastScaling];
        });
    });
}

- (void)disableFastImageScalingAfterScrollingOnMainThread:(id)unused
{
    if (_scrollingByUser || _zoomingByUser || [_scrollView isTracking] ||
        [_scrollView isDragging] || [_scrollView isDecelerating]) {
        return;
    }
    [self setFastImageScalingMode:NO];
}

- (void)completeFastImageScalingModeUpdateOnMainThread:(BOOL)completedMode
{
    _fastImageScalingModeUpdateInFlight = NO;
    if (_desiredFastImageScalingMode != completedMode) {
        [self setFastImageScalingMode:_desiredFastImageScalingMode];
    }
}

- (void)didMoveToWindow
{
    [super didMoveToWindow];
    if ([self isRepositoryWebKitAvailable]) {
        UIWindow *window = [self window];
        CALayer *rootLayer = window != nil ? [window layer] : nil;
        [_wakWindow setRootLayer:rootLayer];
        [_wakWindow setVisible:window != nil];
    }
    [_textInteractionController documentGeometryDidChange];
    [self updateMemoryPressureTimer];
}

- (BOOL)loadURL:(NSURL *)url error:(id *)error
{
    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"request-rejected", 0x40,
                @"scheme=%@ reason=engine-unavailable", LIBDiagnosticURLScheme(url));
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorEngineUnavailable, [self unavailableReason]);
        }
        return NO;
    }

    NSString *scheme = [[url scheme] lowercaseString];
    if (url == nil || (![scheme isEqualToString:@"http"] && ![scheme isEqualToString:@"https"])) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"request-rejected", 0x40,
                @"scheme=%@ reason=unsupported-scheme", LIBDiagnosticURLScheme(url));
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorUnsupportedScheme, @"Enter an HTTP or HTTPS URL");
        }
        return NO;
    }

    unsigned long long residentBytes = LIBCurrentResidentMemorySize();
    unsigned int discardedPages = 0;
    unsigned long long threshold = LIBDeviceProfileBudget(0xc000000ULL, 0x18000000ULL);
    if (residentBytes > threshold) {
        if ([_delegate respondsToSelector:@selector(page:discardInactivePagesForNavigationAtResidentBytes:)]) {
            discardedPages = [_delegate page:self
                discardInactivePagesForNavigationAtResidentBytes:residentBytes];
            if (discardedPages != 0) {
                [[self class] releaseMemoryAfterDiscardingPage];
            }
        }
    }
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogBoundedInternal(0x10, @"navigation-inactive-page-discard", 0x40,
            @"residentBytes=%llu thresholdBytes=%llu discardedPages=%lu queuedBeforeNavigation=%d uiBlocked=0",
            residentBytes, threshold, (unsigned long)discardedPages,
            (int)(discardedPages != 0));
    }

    [self setPageActivityDeferredForMemoryPressure:NO];
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(updatePageActivityDeferralAfterDelayOnMainThread:)
                                               object:nil];
    _pageActivityDeferralGraceDeadline = 0.0;
    _pageActivityDeferralMinimumGraceDeadline = 0.0;
    _pageActivityGraceUpdateScheduled = NO;

    [_currentURL release];
    _currentURL = [url retain];
    _loadingBundledPage = NO;
    _loading = YES;
    _estimatedProgress = 0.05f;
    [_textInteractionController navigationDidStart];

    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogInternal(0x40, @"request-start",
            @"scheme=%@ source=loadURL cachePolicy=%d timeout=60 bundled=0",
            LIBDiagnosticURLScheme(_currentURL), 0);
    }
    NSLog(@"[WebKitLegacy] loading %@", _currentURL);
    if ([_delegate respondsToSelector:@selector(page:didStartLoadingURL:)]) {
        [_delegate page:self didStartLoadingURL:_currentURL];
    }
    LWKRuntimeMetricsRecordCheckpoint(9);

    NSURLRequest *request = [NSURLRequest requestWithURL:url
                                             cachePolicy:NSURLRequestUseProtocolCachePolicy
                                         timeoutInterval:60.0];
    BOOL shouldDefer = [LegacyIOSWebView _shouldDeferPageActivityForLegacyIOS];
    unsigned long long residentBefore = 0;
    if (shouldDefer) {
        residentBefore = LIBCurrentResidentMemorySize();
    }
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogBoundedInternal(0x10, @"navigation-memory-preflight", 0x40,
            @"required=%d residentBytes=%llu queued=1 synchronousOnWebThread=%d uiBlocked=0",
            (int)shouldDefer, residentBefore, (int)shouldDefer);
    }

    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        if (shouldDefer) {
            [LegacyIOSWebView _releaseMemorySynchronouslyForLegacyIOS];
            if ([LIBDiagnostics isCategoryEnabled:0x10]) {
                LIBDiagnosticLogBoundedInternal(0x10, @"navigation-memory-preflight-complete", 0x40,
                    @"residentBytesBefore=%llu residentBytesAfter=%llu uiBlocked=0",
                    residentBefore, LIBCurrentResidentMemorySize());
            }
        }
        [webView _setPageActivityDeferredForLegacyIOS:NO];
        [[webView mainFrame] loadRequest:request];
    });
    return YES;
}

- (BOOL)loadBundledStartPageWithError:(id *)error
{
    return [self loadBundledPageResource:@"LightKitStartPage"
                      displayURLString:@"about:lightkit"
                     originURLString:@"http://lightkit-start.invalid/"
                            smokeTest:NO
                                error:error];
}

- (BOOL)loadStartPageHTMLString:(NSString *)html error:(id *)error
{
    if ([html length] == 0) {
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorLoadFailed,
                                         @"The generated LightKit start page is empty");
        }
        return NO;
    }
    return [self loadBundledPageMarkup:html
                     displayURLString:@"about:lightkit"
                    originURLString:@"http://lightkit-start.invalid/"
                             source:@"start-generated"
                              error:error];
}

- (BOOL)loadBundledSmokeTestWithError:(id *)error
{
    return [self loadBundledPageResource:@"RepositorySmokeTest"
                      displayURLString:@"about:lightkit-smoke"
                     originURLString:@"http://lightkit-smoke.invalid/"
                            smokeTest:YES
                                error:error];
}

- (BOOL)loadBundledPageResource:(NSString *)resource
              displayURLString:(NSString *)displayURLString
             originURLString:(NSString *)originURLString
                    smokeTest:(BOOL)smokeTest
                        error:(id *)error
{
    NSString *source = smokeTest ? @"smoke" : @"start";

    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"request-rejected", 0x40,
                @"scheme=about source=%@ reason=engine-unavailable", source);
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorEngineUnavailable, [self unavailableReason]);
        }
        return NO;
    }

    NSString *path = [[NSBundle mainBundle] pathForResource:resource ofType:@"html"];
    if (path == nil) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"bundled-page-read-error", 0x10,
                @"source=%@ status=missing-resource scheme=about", source);
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorLoadFailed,
                [NSString stringWithFormat:@"%@.html is missing from the application bundle", resource]);
        }
        return NO;
    }

    NSError *readError = nil;
    NSString *markup = [NSString stringWithContentsOfFile:path
                                                 encoding:NSUTF8StringEncoding
                                                    error:&readError];
    if (markup == nil) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"bundled-page-read-error", 0x10,
                @"source=%@ status=read-failed errorDomain=%@ errorCode=%ld", source,
                [readError domain], (long)[readError code]);
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorLoadFailed,
                [NSString stringWithFormat:@"Cannot read %@.html: %@", resource,
                 [readError localizedDescription]]);
        }
        return NO;
    }

    if (smokeTest) {
        NSString *imageEndpoint = LIBSmokeTestEndpointFromEnvironment(@"WEBKIT_LEGACY_IOS_SMOKE_HTTPS_IMAGE_URL");
        NSString *postEndpoint = LIBSmokeTestEndpointFromEnvironment(@"WEBKIT_LEGACY_IOS_SMOKE_HTTPS_POST_URL");
        markup = LIBSmokeTestMarkupByInjectingEndpoint(markup, @"legacy-ios-smoke-https-image-url", imageEndpoint);
        markup = LIBSmokeTestMarkupByInjectingEndpoint(markup, @"legacy-ios-smoke-https-post-url", postEndpoint);
        if (([imageEndpoint length] != 0 || [postEndpoint length] != 0) &&
            [LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogInternal(0x40, @"smoke-network-opt-in",
                @"image=%d post=%d", (int)([imageEndpoint length] != 0),
                (int)([postEndpoint length] != 0));
        }
    }

    return [self loadBundledPageMarkup:markup
                     displayURLString:displayURLString
                    originURLString:originURLString
                             source:source
                              error:error];
}

- (BOOL)loadBundledPageMarkup:(NSString *)markup
             displayURLString:(NSString *)displayURLString
            originURLString:(NSString *)originURLString
                     source:(NSString *)source
                      error:(id *)error
{
    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"request-rejected", 0x40,
                @"scheme=about source=%@ reason=engine-unavailable", source);
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorEngineUnavailable, [self unavailableReason]);
        }
        return NO;
    }
    if ([markup length] == 0) {
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorLoadFailed,
                                         @"The bundled page markup is empty");
        }
        return NO;
    }

    NSURL *displayURL = [NSURL URLWithString:displayURLString];
    NSURL *originURL = [NSURL URLWithString:originURLString];

    [self setPageActivityDeferredForMemoryPressure:NO];
    [_currentURL release];
    _currentURL = [displayURL retain];
    _loadingBundledPage = YES;
    _loading = YES;
    _estimatedProgress = 0.05f;
    [_textInteractionController navigationDidStart];

    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogInternal(0x40, @"request-start",
            @"scheme=about source=%@ originScheme=http bundled=1 markupLength=%lu",
            source, (unsigned long)[markup length]);
    }
    NSLog(@"[WebKitLegacy] loading bundled %@ page", source);
    if ([_delegate respondsToSelector:@selector(page:didStartLoadingURL:)]) {
        [_delegate page:self didStartLoadingURL:_currentURL];
    }
    LWKRuntimeMetricsRecordCheckpoint(9);

    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        [webView _setPageActivityDeferredForLegacyIOS:NO];
        [[webView mainFrame] loadHTMLString:markup baseURL:originURL];
    });
    return YES;
}

- (BOOL)reloadWithError:(id *)error
{
    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"reload-rejected", 0x40,
                @"scheme=%@ reason=engine-unavailable", LIBDiagnosticURLScheme(_currentURL));
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorEngineUnavailable, [self unavailableReason]);
        }
        return NO;
    }
    if (_currentURL == nil) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"reload-rejected", 0x40,
                @"scheme=none reason=no-current-page");
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorUnsupportedScheme, @"There is no page to reload");
        }
        return NO;
    }
    if ([[_currentURL absoluteString] isEqualToString:@"about:lightkit"]) {
        return [self loadBundledStartPageWithError:error];
    }
    if ([[_currentURL absoluteString] isEqualToString:@"about:lightkit-smoke"]) {
        return [self loadBundledSmokeTestWithError:error];
    }

    [self setPageActivityDeferredForMemoryPressure:NO];
    _loading = YES;
    _estimatedProgress = 0.05f;
    [_textInteractionController navigationDidStart];
    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogInternal(0x40, @"request-start",
            @"scheme=%@ source=reload bundled=0", LIBDiagnosticURLScheme(_currentURL));
    }
    NSLog(@"[WebKitLegacy] reloading %@", _currentURL);
    if ([_delegate respondsToSelector:@selector(page:didStartLoadingURL:)]) {
        [_delegate page:self didStartLoadingURL:_currentURL];
    }
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        [webView _setPageActivityDeferredForLegacyIOS:NO];
        [webView reload:nil];
    });
    return YES;
}

- (BOOL)goBackWithError:(id *)error
{
    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"history-navigation-rejected", 0x40,
                @"direction=back scheme=%@ reason=engine-unavailable",
                LIBDiagnosticURLScheme(_currentURL));
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorEngineUnavailable, [self unavailableReason]);
        }
        return NO;
    }
    if (!_canGoBack) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"history-navigation-rejected", 0x40,
                @"direction=back scheme=%@ reason=no-cached-item",
                LIBDiagnosticURLScheme(_currentURL));
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorUnsupportedScheme, @"There is no previous page");
        }
        return NO;
    }
    [self setPageActivityDeferredForMemoryPressure:NO];
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        [webView _setPageActivityDeferredForLegacyIOS:NO];
        BOOL accepted = NO;
        if ([webView canGoBack]) {
            accepted = [webView goBack];
        }
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"history-navigation-dispatch", 0x80,
                @"direction=back accepted=%d uiBlocked=0", (int)accepted);
        }
    });
    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogBoundedInternal(0x40, @"history-navigation", 0x80,
            @"direction=back previousScheme=%@ queued=1", LIBDiagnosticURLScheme(_currentURL));
    }
    return YES;
}

- (BOOL)goForwardWithError:(id *)error
{
    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"history-navigation-rejected", 0x40,
                @"direction=forward scheme=%@ reason=engine-unavailable",
                LIBDiagnosticURLScheme(_currentURL));
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorEngineUnavailable, [self unavailableReason]);
        }
        return NO;
    }
    if (!_canGoForward) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"history-navigation-rejected", 0x40,
                @"direction=forward scheme=%@ reason=no-cached-item",
                LIBDiagnosticURLScheme(_currentURL));
        }
        if (error != NULL) {
            *error = LIBWebViewHostError(LWKPageErrorUnsupportedScheme, @"There is no next page");
        }
        return NO;
    }
    [self setPageActivityDeferredForMemoryPressure:NO];
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        [webView _setPageActivityDeferredForLegacyIOS:NO];
        BOOL accepted = NO;
        if ([webView canGoForward]) {
            accepted = [webView goForward];
        }
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"history-navigation-dispatch", 0x80,
                @"direction=forward accepted=%d uiBlocked=0", (int)accepted);
        }
    });
    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogBoundedInternal(0x40, @"history-navigation", 0x80,
            @"direction=forward previousScheme=%@ queued=1", LIBDiagnosticURLScheme(_currentURL));
    }
    return YES;
}

- (void)enqueueMouseEventType:(int)type timeStamp:(double)timestamp location:(CGPoint)location
{
    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"mouse-forward-rejected", 0x20,
                @"type=%d location=(%.2f,%.2f) reason=engine-unavailable", type,
                (double)location.x, (double)location.y);
        }
        return;
    }
    LegacyIOSWebEvent *event = [[LegacyIOSWebEvent alloc] initWithMouseEventType:type
                                                                      timeStamp:timestamp
                                                                       location:location
                                                                      modifiers:0];
    if (event == nil) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"mouse-forward-rejected", 0x20,
                @"type=%d location=(%.2f,%.2f) reason=event-allocation", type,
                (double)location.x, (double)location.y);
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"mouse-forward", 0x200,
            @"type=%d timestamp=%.6f location=(%.2f,%.2f)", type, timestamp,
            (double)location.x, (double)location.y);
    }
    [_wakWindow sendEvent:event];
    [event release];
}

- (void)enqueueKeyEventType:(int)type text:(NSString *)text timeStamp:(double)timestamp
{
    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"key-forward-rejected", 0x20,
                @"type=%d length=%lu reason=engine-unavailable", type,
                (unsigned long)[text length]);
        }
        return;
    }
    BOOL isTab = [text isEqualToString:@"\t"];
    LegacyIOSWebEvent *event = [[LegacyIOSWebEvent alloc] initWithKeyEventType:type
                                                                  timeStamp:timestamp
                                                                 characters:text
                                                charactersIgnoringModifiers:text
                                                                  modifiers:0
                                                                isRepeating:NO
                                                                  withFlags:0
                                                       withInputManagerHint:nil
                                                                    keyCode:0
                                                                   isTabKey:isTab];
    if (event == nil) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"key-forward-rejected", 0x20,
                @"type=%d length=%lu reason=event-allocation", type,
                (unsigned long)[text length]);
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"key-forward", 0x200,
            @"type=%d timestamp=%.6f length=%lu tab=%d secure=%d", type, timestamp,
            (unsigned long)[text length], (int)isTab, (int)_secureTextEntry);
    }
    [_wakWindow sendEvent:event];
    [event release];
}

- (void)touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event
{
    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"touch-begin-rejected", 0x20,
                @"changed=%lu total=%lu reason=engine-unavailable",
                (unsigned long)[touches count], (unsigned long)[[event allTouches] count]);
        }
        [super touchesBegan:touches withEvent:event];
        return;
    }
    if ([[event allTouches] count] == 1 && [touches count] == 1) {
        _tapCandidate = [touches anyObject];
        _tapStartLocation = [_tapCandidate locationInView:_documentHostView];
        _tapStartViewportLocation = [_tapCandidate locationInView:self];
        _tapStartTimestamp = [_tapCandidate timestamp];
        _touchIsDragging = NO;
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"touch-begin", 0x100,
                @"document=(%.2f,%.2f) viewport=(%.2f,%.2f) zoom=%.4f timestamp=%.6f",
                (double)_tapStartLocation.x, (double)_tapStartLocation.y,
                (double)_tapStartViewportLocation.x, (double)_tapStartViewportLocation.y,
                (double)[_scrollView zoomScale], _tapStartTimestamp);
        }
    } else {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"touch-begin-rejected", 0x40,
                @"changed=%lu total=%lu reason=not-single-touch",
                (unsigned long)[touches count], (unsigned long)[[event allTouches] count]);
        }
        _tapCandidate = nil;
    }
}

- (void)touchesMoved:(NSSet *)touches withEvent:(UIEvent *)event
{
    if (_tapCandidate == nil) {
        return;
    }
    if ([[event allTouches] count] == 1 && [touches containsObject:_tapCandidate]) {
        CGPoint documentLocation = [_tapCandidate locationInView:_documentHostView];
        CGPoint viewportLocation = [_tapCandidate locationInView:self];
        BOOL moved = _touchIsDragging ||
                     !LIBLocationIsWithinTapSlop(_tapStartViewportLocation, viewportLocation);
        if (moved && !_touchIsDragging) {
            _touchIsDragging = YES;
            if ([LIBDiagnostics isCategoryEnabled:0x20]) {
                LIBDiagnosticLogBoundedInternal(0x20, @"touch-candidate-cancel", 0x80,
                    @"phase=moved reason=left-viewport-tap-slop startDocument=(%.2f,%.2f) document=(%.2f,%.2f) startViewport=(%.2f,%.2f) viewport=(%.2f,%.2f) zoom=%.4f",
                    (double)_tapStartLocation.x, (double)_tapStartLocation.y,
                    (double)documentLocation.x, (double)documentLocation.y,
                    (double)_tapStartViewportLocation.x, (double)_tapStartViewportLocation.y,
                    (double)viewportLocation.x, (double)viewportLocation.y,
                    (double)[_scrollView zoomScale]);
            }
        }
    } else {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"touch-candidate-cancel", 0x80,
                @"phase=moved changed=%lu total=%lu reason=touch-set-changed",
                (unsigned long)[touches count], (unsigned long)[[event allTouches] count]);
        }
        _tapCandidate = nil;
        _touchIsDragging = NO;
    }
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event
{
    UITouch *candidate = _tapCandidate;
    BOOL validTap = NO;
    if (candidate != nil && [touches containsObject:candidate] && [[event allTouches] count] == 1) {
        validTap = YES;
    }

    CGPoint startDocument = _tapStartLocation;
    double startTimestamp = _tapStartTimestamp;
    CGPoint endDocument = CGPointZero;
    CGPoint endViewport = CGPointZero;
    double endTimestamp = 0.0;
    if (validTap) {
        endDocument = [candidate locationInView:_documentHostView];
        endViewport = [candidate locationInView:self];
        endTimestamp = [candidate timestamp];
        if (_touchIsDragging ||
            !LIBLocationIsWithinTapSlop(_tapStartViewportLocation, endViewport)) {
            validTap = NO;
        }
    }

    BOOL wasDragging = _touchIsDragging;
    _tapCandidate = nil;
    _touchIsDragging = NO;

    if (!validTap) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"touch-end-rejected", 0x100,
                @"changed=%lu total=%lu wasDragging=%d startDocument=(%.2f,%.2f) endDocument=(%.2f,%.2f) startViewport=(%.2f,%.2f) endViewport=(%.2f,%.2f) zoom=%.4f",
                (unsigned long)[touches count], (unsigned long)[[event allTouches] count],
                (int)wasDragging, (double)startDocument.x, (double)startDocument.y,
                (double)endDocument.x, (double)endDocument.y,
                (double)_tapStartViewportLocation.x, (double)_tapStartViewportLocation.y,
                (double)endViewport.x, (double)endViewport.y,
                (double)[_scrollView zoomScale]);
        }
        return;
    }

    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"tap-forward", 0x100,
            @"startDocument=(%.2f,%.2f) endDocument=(%.2f,%.2f) startViewport=(%.2f,%.2f) endViewport=(%.2f,%.2f) zoom=%.4f duration=%.6f normalizedTarget=1 editableFocused=%d firstResponder=%d",
            (double)startDocument.x, (double)startDocument.y, (double)endDocument.x,
            (double)endDocument.y, (double)_tapStartViewportLocation.x,
            (double)_tapStartViewportLocation.y, (double)endViewport.x, (double)endViewport.y,
            (double)[_scrollView zoomScale], endTimestamp - startTimestamp,
            (int)_editableElementFocused, (int)[self isFirstResponder]);
    }
    [self enqueueMouseEventType:0 timeStamp:startTimestamp location:endDocument];
    [self enqueueMouseEventType:1 timeStamp:endTimestamp location:endDocument];
    [_textInteractionController didCompleteTapAtDocumentPoint:endDocument];
    if (_editableElementFocused && ![self isFirstResponder]) {
        [self becomeFirstResponder];
    }
    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        [self performSelector:@selector(logPageMediaStateOnMainThread:)
                   withObject:[NSNumber numberWithUnsignedInteger:101]
                   afterDelay:1.0];
    }
}

- (void)touchesCancelled:(NSSet *)touches withEvent:(UIEvent *)event
{
    if (_tapCandidate != nil && !_touchIsDragging) {
        if (![_scrollView isTracking] && ![_scrollView isDragging] &&
            ![_scrollView isDecelerating]) {
            LIBScrollInvariantTapErasedWhileScrollIdle++;
        } else {
            LIBScrollInvariantTapErasedByScroll++;
        }
        CGPoint viewportLocation = [_tapCandidate locationInView:self];
        float distance = LIBDistanceBetweenPoints(_tapStartViewportLocation, viewportLocation);
        if (LIBScrollInvariantWorstErasedTapTravel < distance) {
            LIBScrollInvariantWorstErasedTapTravel = distance;
        }
    }
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"touch-cancel", 0x80,
            @"changed=%lu total=%lu hadCandidate=%d dragging=%d",
            (unsigned long)[touches count], (unsigned long)[[event allTouches] count],
            (int)(_tapCandidate != nil), (int)_touchIsDragging);
    }
    _tapCandidate = nil;
    _touchIsDragging = NO;
    LIBReportScrollInvariants(@"touch-cancel");
}

- (void)setKeyboardInputStateOnMainThread:(id)state
{
    BOOL previousFocused = _editableElementFocused;
    BOOL previousSecure = _secureTextEntry;
    BOOL secure = [[state objectForKey:@"secure"] boolValue];
    BOOL secureChanged = previousSecure != secure;
    _editableElementFocused = [[state objectForKey:@"focused"] boolValue];
    _secureTextEntry = secure;

    if (!_editableElementFocused) {
        if ([self isFirstResponder]) {
            [self resignFirstResponder];
        }
    } else {
        [self becomeFirstResponder];
    }
    if (secureChanged && [self isFirstResponder]) {
        [self reloadInputViews];
    }
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"focus-state-apply", 0x100,
            @"previousFocused=%d focused=%d previousSecure=%d secure=%d secureChanged=%d firstResponder=%d keyboardVisible=%d",
            (int)previousFocused, (int)_editableElementFocused, (int)previousSecure,
            (int)_secureTextEntry, (int)secureChanged, (int)[self isFirstResponder],
            (int)_keyboardVisible);
    }
    [_textInteractionController editableElementFocusDidChange:_editableElementFocused];
}

- (void)webView:(LegacyIOSWebView *)webView elementDidFocusNode:(id)node
{
    if (webView != _webView) {
        return;
    }
    BOOL acceptsKeyboard = LIBNodeAcceptsKeyboardInput(node);
    BOOL secure = acceptsKeyboard && LIBNodeUsesSecureTextEntry(node);
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"engine-focus", 0x100,
            @"node=%@ acceptsKeyboard=%d secure=%d",
            [(id<LIBWebDOMNodeAccess>)node nodeName], (int)acceptsKeyboard, (int)secure);
    }
    NSDictionary *state = [NSDictionary dictionaryWithObjectsAndKeys:
        [NSNumber numberWithBool:acceptsKeyboard], @"focused",
        [NSNumber numberWithBool:secure], @"secure", nil];
    [self performSelectorOnMainThread:@selector(setKeyboardInputStateOnMainThread:)
                           withObject:state
                        waitUntilDone:NO];
}

- (void)webView:(LegacyIOSWebView *)webView elementDidBlurNode:(id)node
{
    if (webView != _webView) {
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"engine-blur", 0x100,
            @"previousFocused=%d previousSecure=%d",
            (int)_editableElementFocused, (int)_secureTextEntry);
    }
    NSDictionary *state = [NSDictionary dictionaryWithObjectsAndKeys:
        [NSNumber numberWithBool:NO], @"focused",
        [NSNumber numberWithBool:NO], @"secure", nil];
    [self performSelectorOnMainThread:@selector(setKeyboardInputStateOnMainThread:)
                           withObject:state
                        waitUntilDone:NO];
}

- (void)webView:(LegacyIOSWebView *)webView didReceiveViewportArguments:(id)arguments
{
    if (webView != _webView) {
        return;
    }
    if (![arguments isKindOfClass:[NSDictionary class]]) {
        return;
    }
    id copiedArguments = [arguments copy];
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogBoundedInternal(1, @"viewport-arguments-received", 0x80,
            @"initial=%@ minimum=%@ maximum=%@ userScalable=%@ scheduleMainThreadApply=1",
            [arguments objectForKey:@"initial-scale"], [arguments objectForKey:@"minimum-scale"],
            [arguments objectForKey:@"maximum-scale"], [arguments objectForKey:@"user-scalable"]);
    }
    [self performSelectorOnMainThread:@selector(applyViewportArgumentsOnMainThread:)
                           withObject:copiedArguments
                        waitUntilDone:NO];
    [copiedArguments release];
}

- (BOOL)handleKeyTextCommandForCurrentEvent
{
    return NO;
}

- (BOOL)handleKeyAppCommandForCurrentEvent
{
    return NO;
}

- (void)addInputString:(NSString *)text withFlags:(NSUInteger)flags{
    if ([text length] == 0 || ![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"delegate-insert-rejected", 0x40,
                @"length=%lu flags=%lu engineAvailable=%d", (unsigned long)[text length],
                (unsigned long)flags, (int)[self isRepositoryWebKitAvailable]);
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"delegate-insert", 0x100,
            @"length=%lu flags=%lu secure=%d", (unsigned long)[text length],
            (unsigned long)flags, (int)_secureTextEntry);
    }
    NSString *copiedText = [[text copy] autorelease];
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        [webView insertText:copiedText];
    });
}

- (void)deleteFromInput
{
    [self deleteFromInputWithFlags:0];
}

- (void)deleteFromInputWithFlags:(NSUInteger)flags{
    if (![self isRepositoryWebKitAvailable]) {
        if ([LIBDiagnostics isCategoryEnabled:0x20]) {
            LIBDiagnosticLogBoundedInternal(0x20, @"delegate-delete-rejected", 0x40,
                @"flags=%lu reason=engine-unavailable", (unsigned long)flags);
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"delegate-delete", 0x100,
            @"flags=%lu secure=%d", (unsigned long)flags, (int)_secureTextEntry);
    }
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        [webView deleteBackward:nil];
    });
}

- (CGPoint)contentsPointForWebView:(LegacyIOSWebView *)webView
{
    return _documentVisibleRect.origin;
}

- (CGRect)documentVisibleRectForWebView:(LegacyIOSWebView *)webView
{
    return _documentVisibleRect;
}

- (BOOL)webView:(LegacyIOSWebView *)webView shouldScrollToPoint:(CGPoint)point forFrame:(LegacyIOSWebFrame *)frame
{
    if (webView != _webView || frame != [webView mainFrame]) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"engine-scroll-decision", 0x40,
                @"requested=(%.2f,%.2f) mainFrame=0 decision=engine-default",
                (double)point.x, (double)point.y);
        }
        return YES;
    }
    if (!_scrollingByUser && !_zoomingByUser) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"engine-scroll-decision", 0x100,
                @"requested=(%.2f,%.2f) mainFrame=1 userInteraction=0 decision=schedule-uikit",
                (double)point.x, (double)point.y);
        }
        [self performSelectorOnMainThread:@selector(applyProgrammaticScrollPointOnMainThread:)
                               withObject:[NSValue valueWithCGPoint:point]
                            waitUntilDone:NO];
        return NO;
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        CGPoint offset = [_scrollView contentOffset];
        LIBDiagnosticLogRateLimitedInternal(1, @"engine-scroll-decision", 0x0c,
            @"requested=(%.2f,%.2f) rawUIKit=(%.2f,%.2f) mainFrame=1 scrolling=%d zooming=%d decision=ignore-programmatic",
            (double)point.x, (double)point.y, (double)offset.x, (double)offset.y,
            (int)_scrollingByUser, (int)_zoomingByUser);
    }
    return NO;
}

- (void)webThreadWebViewDidLayout:(LegacyIOSWebView *)webView byScrolling:(BOOL)byScrolling
{
    if (webView != _webView) {
        return;
    }
    LegacyIOSWebFrame *mainFrame = [webView mainFrame];
    LegacyIOSWebFrameView *frameView = [mainFrame frameView];
    id documentView = [frameView documentView];
    CGSize documentSize = documentView != nil ? [documentView frame].size : CGSizeZero;
    if ([LIBDiagnostics isCategoryEnabled:8]) {
        LIBDiagnosticLogRateLimitedInternal(8, @"engine-layout", byScrolling ? 0x18 : 8,
            @"byScrolling=%d documentSize=(%.2fx%.2f) coalescedMainThreadApply=1 layoutTiles=deferred",
            (int)byScrolling, (double)documentSize.width, (double)documentSize.height);
    }
    _pendingDocumentSize = documentSize;
    if (!_documentSizeApplyScheduled) {
        _documentSizeApplyScheduled = YES;
        [self performSelectorOnMainThread:@selector(applyPendingDocumentSizeOnMainThread:)
                               withObject:nil
                            waitUntilDone:NO];
    }
}

- (void)replaceAcceleratedRootLayer:(CALayer *)rootLayer
{
    CALayer *hostLayer = [_wakWindow hostLayer];
    CALayer *incoming = rootLayer == hostLayer ? nil : rootLayer;
    if (_acceleratedRootLayer == incoming &&
        (incoming == nil || [incoming superlayer] == hostLayer)) {
        if ([LIBDiagnostics isCategoryEnabled:8]) {
            LIBDiagnosticLogRateLimitedInternal(8, @"accelerated-root-skip", 0x20,
                @"root=%p host=%p current=%p attached=%d", incoming, hostLayer,
                _acceleratedRootLayer, incoming != nil && [incoming superlayer] == hostLayer);
        }
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:8]) {
        LIBDiagnosticLogBoundedInternal(8, @"accelerated-root-apply", 0x80,
            @"previous=%p next=%p host=%p incomingRootIsHost=%d",
            _acceleratedRootLayer, incoming, hostLayer, (int)(rootLayer == hostLayer));
    }
    [incoming retain];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [_acceleratedRootLayer removeFromSuperlayer];
    [_acceleratedRootLayer release];
    _acceleratedRootLayer = incoming;
    if (_acceleratedRootLayer != nil && hostLayer != nil) {
        [_acceleratedRootLayer removeFromSuperlayer];
        [hostLayer addSublayer:_acceleratedRootLayer];
    }
    [CATransaction commit];
    [_textInteractionController performSelectorOnMainThread:@selector(ensureCaretLayerIsFrontmost)
                                                withObject:nil
                                             waitUntilDone:NO];
}

- (void)_webthread_webView:(LegacyIOSWebView *)webView attachRootLayer:(CALayer *)layer
{
    if (webView == _webView) {
        [self replaceAcceleratedRootLayer:layer];
    }
}

- (void)webView:(LegacyIOSWebView *)webView
    didCreateOrUpdateScrollingLayer:(CALayer *)scrollingLayer
                 withContentsLayer:(CALayer *)contentsLayer
                          scrollSize:(id)scrollSize
                             forNode:(id)node
             allowHorizontalScrollbar:(BOOL)allowHorizontalScrollbar
               allowVerticalScrollbar:(BOOL)allowVerticalScrollbar
{
    if (webView != _webView || scrollingLayer == nil || contentsLayer == nil) {
        return;
    }
    if (!LIBNativeOverflowScrollingIsAvailable()) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-unavailable", 0x10,
                @"scrollLayer=%p contentsLayer=%p node=%p", scrollingLayer, contentsLayer, node);
        }
        return;
    }

    Class scrollClass = LIBNativeOverflowScrollViewClass();
    Class contentClass = LIBNativeOverflowContentViewClass();
    id scrollView = [scrollingLayer delegate];
    BOOL created = NO;
    BOOL needsCommit = NO;

    if (scrollView != nil && ![scrollView isKindOfClass:scrollClass]) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-layer-conflict", 0x40,
                @"scrollLayer=%p delegate=%p delegateClass=%@ node=%p", scrollingLayer,
                scrollView, NSStringFromClass([scrollView class]), node);
        }
        return;
    }

    if (scrollView == nil) {
        SEL initializer = LIBNativeOverflowScrollViewInitializer();
        id (*initializerFunction)(id, SEL, id, id, id) =
            (id (*)(id, SEL, id, id, id))objc_msgSend;
        scrollView = initializerFunction([scrollClass alloc], initializer, scrollingLayer,
                                         node, _documentHostView);
        if (scrollView == nil) {
            if ([LIBDiagnostics isCategoryEnabled:1]) {
                LIBDiagnosticLogBoundedInternal(1, @"native-overflow-create-failed", 0x40,
                    @"stage=scroll-view scrollLayer=%p contentsLayer=%p node=%p",
                    scrollingLayer, contentsLayer, node);
            }
            return;
        }
        id contentView = [[contentClass alloc] initWithLayer:contentsLayer];
        if (contentView == nil) {
            [scrollView setDelegate:nil];
            LIBSetNativeOverflowHostView(scrollView, nil);
            [scrollView release];
            if ([LIBDiagnostics isCategoryEnabled:1]) {
                LIBDiagnosticLogBoundedInternal(1, @"native-overflow-create-failed", 0x40,
                    @"stage=content-view scrollLayer=%p contentsLayer=%p node=%p",
                    scrollingLayer, contentsLayer, node);
            }
            return;
        }
        [(id<LIBNativeOverflowScrollViewAccess>)scrollView setOverflowContentView:contentView];
        [contentView release];
        [_nativeOverflowScrollViewsPendingInsertion addObject:scrollView];
        [scrollView release];
        created = YES;
        needsCommit = YES;
    } else {
        id contentView = [(id<LIBNativeOverflowScrollViewAccess>)scrollView overflowContentView];
        if (contentView == nil) {
            contentView = [[contentClass alloc] initWithLayer:contentsLayer];
            [(id<LIBNativeOverflowScrollViewAccess>)scrollView setOverflowContentView:contentView];
            [contentView release];
            needsCommit = YES;
        } else if ([contentView layer] != contentsLayer) {
            [(id<LIBNativeOverflowScrollViewAccess>)contentView _replaceLayer:contentsLayer];
            needsCommit = YES;
        }
        if (![_nativeOverflowScrollViews containsObject:scrollView] &&
            ![_nativeOverflowScrollViewsPendingInsertion containsObject:scrollView]) {
            [_nativeOverflowScrollViewsPendingInsertion addObject:scrollView];
            needsCommit = YES;
        }
        if ([(id<LIBNativeOverflowScrollViewAccess>)scrollView node] != node) {
            [(id<LIBNativeOverflowScrollViewAccess>)scrollView setNode:node];
            needsCommit = YES;
        }
    }

    LIBSetNativeOverflowHostView(scrollView, _documentHostView);
    if ([scrollView delegate] != self) {
        [scrollView setDelegate:self];
        needsCommit = YES;
    }
    if (![scrollView isDirectionalLockEnabled]) {
        [scrollView setDirectionalLockEnabled:YES];
        needsCommit = YES;
    }
    if ([scrollView scrollsToTop]) {
        [scrollView setScrollsToTop:NO];
        needsCommit = YES;
    }
    if ((BOOL)[scrollView showsHorizontalScrollIndicator] != allowHorizontalScrollbar) {
        [scrollView setShowsHorizontalScrollIndicator:allowHorizontalScrollbar];
        needsCommit = YES;
    }
    if ((BOOL)[scrollView showsVerticalScrollIndicator] != allowVerticalScrollbar) {
        [scrollView setShowsVerticalScrollIndicator:allowVerticalScrollbar];
        needsCommit = YES;
    }

    CGSize requested = scrollSize != nil ? [scrollSize CGSizeValue] : CGSizeZero;
    CGSize sanitized = CGSizeMake(requested.width > 0.0f ? requested.width : 0.0f,
                                  requested.height > 0.0f ? requested.height : 0.0f);
    if (!CGSizeEqualToSize([scrollView contentSize], sanitized)) {
        [scrollView setContentSize:sanitized];
        needsCommit = YES;
    }

    UIGestureRecognizer *recognizer = LIBScrollViewPanGestureRecognizer(scrollView);
    if ([recognizer respondsToSelector:@selector(_setHysteresis:)]) {
        CGFloat zoom = [_scrollView zoomScale];
        if (zoom < 0.25f) {
            zoom = 0.25f;
        }
        [recognizer _setHysteresis:(float)(1.0 / zoom)];
    }

    if (!needsCommit) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogRateLimitedInternal(1, @"native-overflow-update-skip", 0x20,
                @"view=%p scrollLayer=%p contentsLayer=%p size=(%.2fx%.2f)", scrollView,
                scrollingLayer, contentsLayer, (double)sanitized.width,
                (double)sanitized.height);
        }
    } else {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-create-update", 0x200,
                @"created=%d view=%p scrollLayer=%p contentsLayer=%p node=%p size=(%.2fx%.2f) horizontal=%d vertical=%d active=%lu pending=%lu",
                (int)created, scrollView, scrollingLayer, contentsLayer, node,
                (double)sanitized.width, (double)sanitized.height,
                (int)allowHorizontalScrollbar, (int)allowVerticalScrollbar,
                (unsigned long)[_nativeOverflowScrollViews count],
                (unsigned long)[_nativeOverflowScrollViewsPendingInsertion count]);
        }
    }
}

- (void)webView:(LegacyIOSWebView *)webView
    willRemoveScrollingLayer:(CALayer *)scrollingLayer
            withContentsLayer:(CALayer *)contentsLayer
                     forNode:(id)node
{
    if (webView != _webView || scrollingLayer == nil) {
        return;
    }
    id scrollView = [scrollingLayer delegate];
    if (![self isNativeOverflowScrollView:scrollView]) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-remove-missing", 0x80,
                @"scrollLayer=%p contentsLayer=%p delegate=%p node=%p", scrollingLayer,
                contentsLayer, scrollView, node);
        }
        return;
    }

    [self synchronizeNativeOverflowScrollView:scrollView userScroll:NO];
    [_nativeOverflowScrollViewsInInteraction removeObject:scrollView];
    id oldSuperview = [scrollView superview];
    if (oldSuperview == nil) {
        oldSuperview = _documentHostView;
    }
    [(id<LIBNativeOverflowScrollViewAccess>)scrollView setBeingRemoved:YES];
    if ([scrollView respondsToSelector:@selector(_webCustomViewWillBeRemovedFromSuperview)]) {
        [scrollView performSelector:@selector(_webCustomViewWillBeRemovedFromSuperview)];
    }

    BOOL alreadyPending = NO;
    NSEnumerator *enumerator = [_nativeOverflowScrollViewsPendingDeletion objectEnumerator];
    NSDictionary *pending;
    while ((pending = [enumerator nextObject]) != nil) {
        if ([pending objectForKey:@"scrollView"] == scrollView) {
            alreadyPending = YES;
            break;
        }
    }
    if (!alreadyPending) {
        NSDictionary *deletion = [NSDictionary dictionaryWithObjectsAndKeys:
            scrollView, @"scrollView", oldSuperview, @"oldSuperview", nil];
        [_nativeOverflowScrollViewsPendingDeletion addObject:deletion];
    }

    [scrollingLayer removeFromSuperlayer];
    [(id<LIBNativeOverflowScrollViewAccess>)scrollView setBeingRemoved:NO];
    [(LIBWAKDocumentHostView *)_documentHostView removeLegacyOverflowSubview:scrollView];
    [_nativeOverflowScrollViews removeObject:scrollView];
    [_nativeOverflowScrollViewsPendingInsertion removeObject:scrollView];
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogBoundedInternal(1, @"native-overflow-remove", 0x200,
            @"view=%p scrollLayer=%p contentsLayer=%p node=%p active=%lu pendingDeletion=%lu",
            scrollView, scrollingLayer, contentsLayer, node,
            (unsigned long)[_nativeOverflowScrollViews count],
            (unsigned long)[_nativeOverflowScrollViewsPendingDeletion count]);
    }
}

- (void)webViewDidCommitCompositingLayerChanges:(LegacyIOSWebView *)webView
{
    if (webView != _webView) {
        return;
    }
    if ([self isRepositoryWebKitAvailable]) {
        [[webView _fixedPositionContent] compositingLayerChangesCommitted];
    }
    if ([_nativeOverflowScrollViewsPendingInsertion count] == 0 &&
        [_nativeOverflowScrollViewsPendingDeletion count] == 0) {
        return;
    }

    NSArray *inserted = [[_nativeOverflowScrollViewsPendingInsertion copy] autorelease];
    [_nativeOverflowScrollViewsPendingInsertion removeAllObjects];
    unsigned long insertedCount = [inserted count];
    NSEnumerator *insertionEnumerator = [inserted objectEnumerator];
    id scrollView;
    while ((scrollView = [insertionEnumerator nextObject]) != nil) {
        CALayer *scrollLayer = [scrollView layer];
        CALayer *scrollParent = [scrollLayer superlayer];
        unsigned int scrollIndex = LIBIndexOfLayerInSuperlayer(scrollLayer);
        CALayer *contentLayer = nil;
        if ([scrollView respondsToSelector:@selector(overflowContentView)]) {
            contentLayer = [[(id<LIBNativeOverflowScrollViewAccess>)scrollView overflowContentView] layer];
        }
        CALayer *contentParent = [contentLayer superlayer];
        unsigned int contentIndex = LIBIndexOfLayerInSuperlayer(contentLayer);

        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        [(LIBWAKDocumentHostView *)_documentHostView addLegacyOverflowSubview:scrollView];
        [(id<LIBNativeOverflowScrollViewAccess>)scrollView fixUpViewAfterInsertion];
        BOOL scrollRestored = LIBRestoreLayerParent(scrollLayer, scrollParent, scrollIndex);
        BOOL contentRestored = LIBRestoreLayerParent(contentLayer, contentParent, contentIndex);
        [CATransaction commit];
        [_nativeOverflowScrollViews addObject:scrollView];

        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-layer-parent", 0x40,
                @"view=%p scrollLayerParent=%p scrollLayerParentNow=%p scrollLayerRestored=%d contentLayerParent=%p contentLayerParentNow=%p contentLayerRestored=%d",
                scrollView, scrollParent, [scrollLayer superlayer], (int)scrollRestored,
                contentParent, [contentLayer superlayer], (int)contentRestored);
        }
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            id superview = [scrollView superview];
            id window = [scrollView window];
            UIGestureRecognizer *recognizer = LIBScrollViewPanGestureRecognizer(scrollView);
            CGRect frame = [scrollView frame];
            CGSize contentSize = [scrollView contentSize];
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-inserted", 0x40,
                @"view=%p superview=%p window=%p frame=(%.2f,%.2f %.2fx%.2f) contentSize=(%.2fx%.2f) panRecognizer=%p panView=%p panEnabled=%d",
                scrollView, superview, window, (double)frame.origin.x,
                (double)frame.origin.y, (double)frame.size.width, (double)frame.size.height,
                (double)contentSize.width, (double)contentSize.height, recognizer,
                recognizer != nil ? [recognizer view] : nil,
                recognizer != nil ? (int)[recognizer isEnabled] : 0);
        }
        if ([scrollView superview] == nil || [scrollView window] == nil ||
            LIBScrollViewPanGestureRecognizer(scrollView) == nil ||
            [LIBScrollViewPanGestureRecognizer(scrollView) view] == nil) {
            LIBScrollInvariantOverflowViewDetached++;
        }
    }
    LIBReportScrollInvariants(@"overflow-commit");

    NSArray *deleted = [[_nativeOverflowScrollViewsPendingDeletion copy] autorelease];
    [_nativeOverflowScrollViewsPendingDeletion removeAllObjects];
    unsigned long deletedCount = [deleted count];
    NSEnumerator *deletionEnumerator = [deleted objectEnumerator];
    NSDictionary *deletion;
    while ((deletion = [deletionEnumerator nextObject]) != nil) {
        id removedScrollView = [deletion objectForKey:@"scrollView"];
        id oldSuperview = [deletion objectForKey:@"oldSuperview"];
        if ([oldSuperview respondsToSelector:@selector(_webCustomViewWasRemovedFromSuperview:)]) {
            [oldSuperview performSelector:@selector(_webCustomViewWasRemovedFromSuperview:)
                               withObject:removedScrollView];
        }
        [removedScrollView setDelegate:nil];
        LIBSetNativeOverflowHostView(removedScrollView, nil);
        [(id<LIBNativeOverflowScrollViewAccess>)removedScrollView setNode:nil];
    }

    if ([_nativeOverflowScrollViews count] != 0 || insertedCount != 0 || deletedCount != 0) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogBoundedInternal(1, @"native-overflow-commit", 0x200,
                @"active=%lu inserted=%lu deleted=%lu",
                (unsigned long)[_nativeOverflowScrollViews count], insertedCount, deletedCount);
        }
    }
}

- (void)removeAllNativeOverflowScrollViews
{
    if (_nativeOverflowScrollViews == nil && _nativeOverflowScrollViewsPendingInsertion == nil &&
        _nativeOverflowScrollViewsPendingDeletion == nil) {
        return;
    }
    NSMutableSet *allScrollViews = [NSMutableSet set];
    if (_nativeOverflowScrollViews != nil) {
        [allScrollViews unionSet:_nativeOverflowScrollViews];
    }
    if (_nativeOverflowScrollViewsPendingInsertion != nil) {
        [allScrollViews unionSet:_nativeOverflowScrollViewsPendingInsertion];
    }

    NSArray *deleted = [[_nativeOverflowScrollViewsPendingDeletion copy] autorelease];
    unsigned long deletedCount = [deleted count];
    NSEnumerator *deletionEnumerator = [deleted objectEnumerator];
    NSDictionary *deletion;
    while ((deletion = [deletionEnumerator nextObject]) != nil) {
        id scrollView = [deletion objectForKey:@"scrollView"];
        id oldSuperview = [deletion objectForKey:@"oldSuperview"];
        [(LIBWAKDocumentHostView *)_documentHostView removeLegacyOverflowSubview:scrollView];
        if ([oldSuperview respondsToSelector:@selector(_webCustomViewWasRemovedFromSuperview:)]) {
            [oldSuperview performSelector:@selector(_webCustomViewWasRemovedFromSuperview:)
                               withObject:scrollView];
        }
        [self synchronizeNativeOverflowScrollView:scrollView userScroll:NO];
        [scrollView setDelegate:nil];
        [(id<LIBNativeOverflowScrollViewAccess>)scrollView prepareForRemoval];
        LIBSetNativeOverflowHostView(scrollView, nil);
        [(id<LIBNativeOverflowScrollViewAccess>)scrollView setNode:nil];
        [allScrollViews removeObject:scrollView];
    }

    NSEnumerator *activeEnumerator = [allScrollViews objectEnumerator];
    id scrollView;
    while ((scrollView = [activeEnumerator nextObject]) != nil) {
        [self synchronizeNativeOverflowScrollView:scrollView userScroll:NO];
        id oldSuperview = [scrollView superview];
        if (oldSuperview == nil) {
            oldSuperview = _documentHostView;
        }
        [(id<LIBNativeOverflowScrollViewAccess>)scrollView setBeingRemoved:YES];
        if ([scrollView respondsToSelector:@selector(_webCustomViewWillBeRemovedFromSuperview)]) {
            [scrollView performSelector:@selector(_webCustomViewWillBeRemovedFromSuperview)];
        }
        [[scrollView layer] removeFromSuperlayer];
        [(id<LIBNativeOverflowScrollViewAccess>)scrollView setBeingRemoved:NO];
        [(LIBWAKDocumentHostView *)_documentHostView removeLegacyOverflowSubview:scrollView];
        if ([oldSuperview respondsToSelector:@selector(_webCustomViewWasRemovedFromSuperview:)]) {
            [oldSuperview performSelector:@selector(_webCustomViewWasRemovedFromSuperview:)
                               withObject:scrollView];
        }
        [scrollView setDelegate:nil];
        [(id<LIBNativeOverflowScrollViewAccess>)scrollView prepareForRemoval];
        LIBSetNativeOverflowHostView(scrollView, nil);
        [(id<LIBNativeOverflowScrollViewAccess>)scrollView setNode:nil];
    }

    unsigned long removedCount = [allScrollViews count] + deletedCount;
    [_nativeOverflowScrollViews removeAllObjects];
    [_nativeOverflowScrollViewsPendingInsertion removeAllObjects];
    [_nativeOverflowScrollViewsPendingDeletion removeAllObjects];
    [_nativeOverflowScrollViewsInInteraction removeAllObjects];
    _nativeOverflowScrollUpdateGeneration++;
    [_pendingNativeOverflowScrollUpdates removeAllObjects];
    [_nativeOverflowScrollUpdatesInFlight removeAllObjects];
    if (removedCount != 0 && [LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogBoundedInternal(1, @"native-overflow-remove-all", 0x40,
            @"removed=%lu", removedCount);
    }
}

- (void)loadBrowserSchemeRedirectOnMainThread:(NSURL *)url
{
    NSError *error = nil;
    if (![self loadURL:url error:&error] && error != nil) {
        [self notifyLoadFailedOnMainThread:error];
    }
}

- (id)webThreadWebView:(LegacyIOSWebView *)webView
              resource:(id)resource
         willSendRequest:(NSURLRequest *)request
        redirectResponse:(NSURLResponse *)redirectResponse
          fromDataSource:(id)dataSource
{
    if (webView != _webView || !_constrainedSubresourcePolicyEnabled) {
        return request;
    }
    NSURL *requestURL = [request URL];
    NSURL *mainDocumentURL = [request mainDocumentURL];
    BOOL blocked = [LWKConstrainedSitePolicy shouldBlockSubresourceURL:requestURL
                                                      mainDocumentURL:mainDocumentURL
                                                      constrainedDevice:YES];
    if (blocked) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"constrained-subresource-block", 0x100,
                @"mainHost=%@ host=%@ path=%@ method=%@ uiBlocked=0",
                [mainDocumentURL host], [requestURL host],
                LIBDiagnosticSingleLineString([requestURL path], 0x100),
                [request HTTPMethod]);
        }
        return nil;
    }

    NSString *scheme = [[requestURL scheme] lowercaseString];
    BOOL http = [scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"];
    if (http && [[request valueForHTTPHeaderField:@"Save-Data"] length] == 0) {
        NSMutableURLRequest *mutableRequest = [[request mutableCopy] autorelease];
        [mutableRequest setValue:@"on" forHTTPHeaderField:@"Save-Data"];
        if ((mainDocumentURL == nil || [requestURL isEqual:mainDocumentURL]) &&
            [LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"constrained-data-saver", 0x40,
                @"host=%@ path=%@ header=Save-Data:on uiBlocked=0",
                [requestURL host],
                LIBDiagnosticSingleLineString([requestURL path], 0x100));
        }
        return mutableRequest;
    }
    return request;
}

- (void)webView:(LegacyIOSWebView *)webView
    decidePolicyForNavigationAction:(NSDictionary *)actionInformation
                            request:(NSURLRequest *)request
                              frame:(LegacyIOSWebFrame *)frame
                   decisionListener:(id<LegacyIOSWebPolicyDecisionListener>)listener
{
    if (webView != _webView) {
        [(id<LIBWebPolicyDecisionListenerAccess>)listener ignore];
        return;
    }
    NSURL *url = [request URL];
    NSString *scheme = [[url scheme] lowercaseString];
    BOOL safariHTTPS = [scheme isEqualToString:@"x-safari-https"];
    BOOL safariHTTP = [scheme isEqualToString:@"x-safari-http"];
    if (!safariHTTPS && !safariHTTP) {
        [(id<LIBWebPolicyDecisionListenerAccess>)listener use];
        return;
    }

    NSString *absoluteString = [url absoluteString];
    NSRange schemeRange = [absoluteString rangeOfString:@":"];
    NSURL *redirectURL = nil;
    if (schemeRange.location == NSNotFound) {
        redirectURL = nil;
    } else {
        NSString *targetScheme = safariHTTPS ? @"https" : @"http";
        NSString *remainder = [absoluteString substringFromIndex:schemeRange.location];
        NSString *redirectString = [NSString stringWithFormat:@"%@%@", targetScheme, remainder];
        redirectURL = [NSURL URLWithString:redirectString];
    }
    NSString *targetScheme = [[redirectURL scheme] lowercaseString];
    BOOL valid = NO;
    if ([redirectURL host] != nil) {
        if (safariHTTPS) {
            valid = [targetScheme isEqualToString:@"https"];
        } else {
            valid = [targetScheme isEqualToString:@"http"];
        }
    }
    [(id<LIBWebPolicyDecisionListenerAccess>)listener ignore];
    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogBoundedInternal(0x40, @"browser-scheme-redirect", 0x40,
            @"sourceScheme=%@ targetScheme=%@ valid=%d uiBlocked=0", scheme,
            valid ? targetScheme : @"none", (int)valid);
    }
    if (valid) {
        [self performSelectorOnMainThread:@selector(loadBrowserSchemeRedirectOnMainThread:)
                               withObject:redirectURL
                            waitUntilDone:NO];
    }
}

- (void)webView:(LegacyIOSWebView *)webView
    decidePolicyForMIMEType:(NSString *)mimeType
                    request:(NSURLRequest *)request
                      frame:(LegacyIOSWebFrame *)frame
           decisionListener:(id<LegacyIOSWebPolicyDecisionListener>)listener
{
    if (webView != _webView || frame == nil) {
        [(id<LIBWebPolicyDecisionListenerAccess>)listener ignore];
        return;
    }
    if ([LegacyIOSWebView canShowMIMEType:mimeType]) {
        [(id<LIBWebPolicyDecisionListenerAccess>)listener use];
        return;
    }
    NSURL *url = [request URL];
    NSString *scheme = [[url scheme] lowercaseString];
    if (frame == [webView mainFrame] &&
        ([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"])) {
        [(id<LIBWebPolicyDecisionListenerAccess>)listener ignore];
        NSString *filename = [[url path] lastPathComponent];
        if ([filename length] == 0) {
            filename = @"download";
        }
        NSDictionary *download = [NSDictionary dictionaryWithObjectsAndKeys:
            url, @"URL", filename, @"Filename", nil];
        [self performSelectorOnMainThread:@selector(notifyDownloadRequestedOnMainThread:)
                               withObject:download
                            waitUntilDone:NO];
    } else {
        [(id<LIBWebPolicyDecisionListenerAccess>)listener ignore];
    }
}

- (void)webView:(LegacyIOSWebView *)webView didStartProvisionalLoadForFrame:(LegacyIOSWebFrame *)frame
{
    LIBLockRepositoryWebThread();
    if (frame == [webView mainFrame]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogInternal(0x40, @"provisional-start",
                @"scheme=%@ mainFrame=1", LIBDiagnosticURLScheme(_currentURL));
        }
        [self performSelectorOnMainThread:@selector(notifyLoadStartedOnMainThread:)
                               withObject:nil
                            waitUntilDone:NO];
    }
}

- (void)webView:(LegacyIOSWebView *)webView didCommitLoadForFrame:(LegacyIOSWebFrame *)frame
{
    LIBLockRepositoryWebThread();
    if (frame == [webView mainFrame]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogInternal(0x40, @"response-commit",
                @"scheme=%@ mainFrame=1 status=committed",
                LIBDiagnosticURLScheme(_currentURL));
        }
        [self performSelectorOnMainThread:@selector(refreshNavigationStateOnMainThread:)
                               withObject:nil
                            waitUntilDone:NO];
    }
}

- (void)webView:(LegacyIOSWebView *)webView didFirstLayoutInFrame:(LegacyIOSWebFrame *)frame
{
    LIBLockRepositoryWebThread();
    if (frame != [webView mainFrame]) {
        return;
    }
    LegacyIOSWAKWindow *wakWindow = _wakWindow;
    int tilingMode = [wakWindow tilingMode];
    if (tilingMode == 4) {
        if ([LIBDiagnostics isCategoryEnabled:8]) {
            LIBDiagnosticLogBoundedInternal(8, @"first-layout-tiling-apply", 0x40,
                @"previousMode=%d nextMode=%d", 4, 0);
        }
        [wakWindow setTilingMode:0];
        NSLog(@"[WebKitLegacy] first layout re-enabled page tiling");
    } else if ([LIBDiagnostics isCategoryEnabled:8]) {
        LIBDiagnosticLogBoundedInternal(8, @"first-layout-tiling-skip", 0x40,
            @"previousMode=%d reason=not-disabled", tilingMode);
    }
}

- (void)webView:(LegacyIOSWebView *)webView didChangeLocationWithinPageForFrame:(LegacyIOSWebFrame *)frame
{
    LIBLockRepositoryWebThread();
    if (frame == [webView mainFrame]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"location-change", 0x100,
                @"scheme=%@ mainFrame=1 phase=same-document-or-redirect",
                LIBDiagnosticURLScheme(_currentURL));
        }
        [self performSelectorOnMainThread:@selector(refreshNavigationStateOnMainThread:)
                               withObject:nil
                            waitUntilDone:NO];
    }
}

- (void)webView:(LegacyIOSWebView *)webView didReceiveTitle:(NSString *)title forFrame:(LegacyIOSWebFrame *)frame
{
    LIBLockRepositoryWebThread();
    if (frame == [webView mainFrame]) {
        [self performSelectorOnMainThread:@selector(notifyTitleChangedOnMainThread:)
                               withObject:title
                            waitUntilDone:NO];
    }
}

- (void)webView:(LegacyIOSWebView *)webView didFinishLoadForFrame:(LegacyIOSWebFrame *)frame
{
    LIBLockRepositoryWebThread();
    if (frame == [webView mainFrame]) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogInternal(0x40, @"engine-load-finish",
                @"scheme=%@ mainFrame=1 status=finished", LIBDiagnosticURLScheme(_currentURL));
        }
        [self performSelectorOnMainThread:@selector(notifyLoadFinishedOnMainThread:)
                               withObject:nil
                            waitUntilDone:NO];
    }
}

- (void)webView:(LegacyIOSWebView *)webView didFailLoadWithError:(NSError *)error forFrame:(LegacyIOSWebFrame *)frame
{
    LIBLockRepositoryWebThread();
    if (frame != [webView mainFrame]) {
        return;
    }
    if (LIBErrorRepresentsHandledContent(error)) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogInternal(0x40, @"engine-load-handled",
                @"phase=committed scheme=%@ errorCode=%ld contentOwner=media",
                LIBDiagnosticURLScheme(_currentURL), (long)[error code]);
        }
        [self performSelectorOnMainThread:@selector(notifyLoadFinishedOnMainThread:)
                               withObject:nil
                            waitUntilDone:NO];
    } else {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogInternal(0x40, @"engine-load-error",
                @"phase=committed scheme=%@ errorDomain=%@ errorCode=%ld",
                LIBDiagnosticURLScheme(_currentURL), [error domain], (long)[error code]);
        }
        [self performSelectorOnMainThread:@selector(notifyLoadFailedOnMainThread:)
                               withObject:error
                            waitUntilDone:NO];
    }
}

- (void)webView:(LegacyIOSWebView *)webView
    didFailProvisionalLoadWithError:(NSError *)error
                           forFrame:(LegacyIOSWebFrame *)frame
{
    LIBLockRepositoryWebThread();
    if (frame != [webView mainFrame]) {
        return;
    }
    if (LIBErrorRepresentsHandledContent(error)) {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogInternal(0x40, @"engine-load-handled",
                @"phase=provisional scheme=%@ errorCode=%ld contentOwner=media",
                LIBDiagnosticURLScheme(_currentURL), (long)[error code]);
        }
        [self performSelectorOnMainThread:@selector(notifyLoadFinishedOnMainThread:)
                               withObject:nil
                            waitUntilDone:NO];
    } else {
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogInternal(0x40, @"engine-load-error",
                @"phase=provisional scheme=%@ errorDomain=%@ errorCode=%ld",
                LIBDiagnosticURLScheme(_currentURL), [error domain], (long)[error code]);
        }
        [self performSelectorOnMainThread:@selector(notifyLoadFailedOnMainThread:)
                               withObject:error
                            waitUntilDone:NO];
    }
}

- (void)webView:(LegacyIOSWebView *)webView addMessageToConsole:(NSDictionary *)message withSource:(NSString *)source
{
    if (webView != _webView || ![LIBDiagnostics isCategoryEnabled:0x40]) {
        return;
    }
    id sourceURLValue = [message objectForKey:@"sourceURL"];
    NSURL *sourceURL = nil;
    if ([sourceURLValue isKindOfClass:[NSString class]]) {
        sourceURL = [NSURL URLWithString:sourceURLValue];
    }
    LIBDiagnosticLogBoundedInternal(0x40, @"console-message", 0x100,
        @"source=%@ level=%@ sourceScheme=%@ sourceHost=%@ line=%@ column=%@ message=%@",
        LIBDiagnosticSingleLineString(source, 0x40),
        LIBDiagnosticSingleLineString([message objectForKey:@"MessageLevel"], 0x40),
        LIBDiagnosticURLScheme(sourceURL),
        [[sourceURL host] length] != 0 ? [sourceURL host] : @"none",
        [message objectForKey:@"lineNumber"], [message objectForKey:@"columnNumber"],
        LIBDiagnosticSingleLineString([message objectForKey:@"message"], 0x300));
}

- (void)progressStarted:(NSNotification *)notification
{
    if ([notification object] != _webView) {
        return;
    }
    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogBoundedInternal(0x40, @"progress-start", 0x80,
            @"scheme=%@ progress=0.05", LIBDiagnosticURLScheme(_currentURL));
    }
    [self performSelectorOnMainThread:@selector(setEstimatedProgressOnMainThread:)
                           withObject:[NSNumber numberWithFloat:0.05f]
                        waitUntilDone:NO];
}

- (void)progressEstimateChanged:(NSNotification *)notification
{
    if ([notification object] != _webView) {
        return;
    }
    id progressValue = [[notification userInfo] objectForKey:WebViewProgressEstimatedProgressKey];
    if (progressValue == nil) {
        LegacyIOSWebView *webView = _webView;
        LIBRunOnRepositoryWebThread(self, ^{
            NSNumber *progress = [NSNumber numberWithDouble:[webView estimatedProgress]];
            [self performSelectorOnMainThread:@selector(setEstimatedProgressOnMainThread:)
                                   withObject:progress
                                waitUntilDone:NO];
        });
    } else {
        [self performSelectorOnMainThread:@selector(setEstimatedProgressOnMainThread:)
                               withObject:progressValue
                            waitUntilDone:NO];
    }
}

- (void)logPageMediaStateOnMainThread:(id)stageNumber
{
    if (![LIBDiagnostics isCategoryEnabled:0x40] || ![self isRepositoryWebKitAvailable]) {
        return;
    }
    unsigned int stage = (unsigned int)[stageNumber unsignedIntegerValue];
    BOOL autoplayProbe = NO;
    if (stage == 3) {
        autoplayProbe = [[NSUserDefaults standardUserDefaults] boolForKey:@"WEBKIT_LEGACY_IOS_MEDIA_AUTOPLAY_PROBE"];
    }
    NSURL *currentURL = _currentURL;
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        if (autoplayProbe) {
            NSString *result = [webView stringByEvaluatingJavaScriptFromString:@"(function(){var videos=document.getElementsByTagName('video');if(!videos.length)return 'no-video';if(window.__legacyIOSMediaAutoplayProbeAttempted)return 'already-attempted';window.__legacyIOSMediaAutoplayProbeAttempted=true;var video=videos[0];try{var result=video.play();return 'play-called promise='+(!!result&&typeof result.then==='function')+' network='+video.networkState+' ready='+video.readyState;}catch(e){return 'play-threw '+String(e&&e.name||e)+' '+String(e&&e.message||'');}})()"];
            LIBDiagnosticLogInternal(0x40, @"page-media-play-probe",
                @"scheme=%@ result=%@", LIBDiagnosticURLScheme(currentURL),
                LIBDiagnosticSingleLineString(result, 0x200));
        }
        NSString *state = [webView stringByEvaluatingJavaScriptFromString:@"(function(){function clean(value){try{return String(value).replace(/[\\r\\n|]/g,' ');}catch(e){return 'exception';}}function clip(value,limit){value=clean(value);return value.length>limit?value.slice(0,limit):value;}function endpoint(value){if(!value)return '';try{var a=document.createElement('a');a.href=value;return clean(a.protocol+'//'+a.hostname);}catch(e){return 'invalid';}}function mediaDescription(value){if(!value)return '';try{var a=document.createElement('a');a.href=value;var result=[clean(a.protocol+'//'+a.hostname)];var keys=['itag','mime'];for(var i=0;i<keys.length;i++){var match=a.search.match(new RegExp('[?&]'+keys[i]+'=([^&]+)'));if(match)result.push(keys[i]+':'+clean(decodeURIComponent(match[1])));}return result.join(',');}catch(e){return 'invalid';}}function support(element,type){try{return clean(element.canPlayType(type)||'empty');}catch(e){return 'throw';}}function nodeDescription(node,index){if(!node||!node.getBoundingClientRect)return '';var rect=node.getBoundingClientRect();var style=window.getComputedStyle?window.getComputedStyle(node):null;return 'a'+index+'={tag:'+clip(node.tagName||'node',24)+',id:'+clip(node.id||'',64)+',class:'+clip(node.className||'',128)+',rect:'+clean(rect.left)+','+clean(rect.top)+' '+clean(rect.width)+'x'+clean(rect.height)+',offset:'+clean(node.offsetWidth)+'x'+clean(node.offsetHeight)+',client:'+clean(node.clientWidth)+'x'+clean(node.clientHeight)+',display:'+(style?clean(style.display):'unknown')+',position:'+(style?clean(style.position):'unknown')+',cssSize:'+(style?clean(style.width):'unknown')+'x'+(style?clean(style.height):'unknown')+',minSize:'+(style?clean(style.minWidth):'unknown')+'x'+(style?clean(style.minHeight):'unknown')+',maxSize:'+(style?clean(style.maxWidth):'unknown')+'x'+(style?clean(style.maxHeight):'unknown')+',overflow:'+(style?clean(style.overflow):'unknown')+',background:'+(style?clean(style.backgroundColor):'unknown')+',z:'+(style?clean(style.zIndex):'unknown')+',inline:'+clip(node.getAttribute&&node.getAttribute('style')||'',192)+'}';}var probe=document.createElement('video');var videos=document.getElementsByTagName('video');var values=['ready='+clean(document.readyState),'ua='+clean(navigator.userAgent),'videoCount='+videos.length,'platform='+clean(navigator.platform),'vendor='+clean(navigator.vendor),'touchPoints='+clean(navigator.maxTouchPoints),'viewport='+clean(window.innerWidth)+'x'+clean(window.innerHeight),'outer='+clean(window.outerWidth)+'x'+clean(window.outerHeight),'screen='+clean(screen.width)+'x'+clean(screen.height),'available='+clean(screen.availWidth)+'x'+clean(screen.availHeight),'dpr='+clean(window.devicePixelRatio),'orientation='+clean(window.orientation),'documentClient='+clean(document.documentElement.clientWidth)+'x'+clean(document.documentElement.clientHeight),'documentScroll='+clean(document.documentElement.scrollWidth)+'x'+clean(document.documentElement.scrollHeight),'bodyClient='+(document.body?clean(document.body.clientWidth)+'x'+clean(document.body.clientHeight):'none'),'bodyScroll='+(document.body?clean(document.body.scrollWidth)+'x'+clean(document.body.scrollHeight):'none'),'visualViewport='+(window.visualViewport?clean(window.visualViewport.width)+'x'+clean(window.visualViewport.height):'undefined'),'MediaSource='+typeof window.MediaSource,'WebKitMediaSource='+typeof window.WebKitMediaSource,'Promise='+typeof window.Promise,'fetch='+typeof window.fetch,'URL='+typeof window.URL,'Symbol='+typeof window.Symbol,'Map='+typeof window.Map,'Set='+typeof window.Set,'MutationObserver='+typeof window.MutationObserver,'IntersectionObserver='+typeof window.IntersectionObserver,'customElements='+typeof window.customElements,'WebAssembly='+typeof window.WebAssembly,'mp4='+support(probe,'video/mp4'),'avcAac='+support(probe,'video/mp4; codecs=\"avc1.42E01E, mp4a.40.2\"'),'hls='+support(probe,'application/vnd.apple.mpegurl'),'webmVp9='+support(probe,'video/webm; codecs=\"vp9, opus\"')];for(var i=0;i<videos.length&&i<3;i++){var video=videos[i];var errorCode=video.error?video.error.code:0;var sources=video.getElementsByTagName('source');var sourceTypes=[];var rect=video.getBoundingClientRect();var style=window.getComputedStyle?window.getComputedStyle(video):null;for(var j=0;j<sources.length&&j<3;j++)sourceTypes.push(clean(sources[j].type||'none'));values.push('v'+i+'={src:'+mediaDescription(video.getAttribute('src'))+',current:'+mediaDescription(video.currentSrc)+',network:'+video.networkState+',ready:'+video.readyState+',error:'+errorCode+',paused:'+video.paused+',ended:'+video.ended+',time:'+clean(video.currentTime)+',duration:'+clean(video.duration)+',rate:'+clean(video.playbackRate)+',size:'+video.videoWidth+'x'+video.videoHeight+',rect:'+clean(rect.left)+','+clean(rect.top)+' '+clean(rect.width)+'x'+clean(rect.height)+',display:'+(style?clean(style.display):'unknown')+',position:'+(style?clean(style.position):'unknown')+',cssSize:'+(style?clean(style.width):'unknown')+'x'+(style?clean(style.height):'unknown')+',visibility:'+(style?clean(style.visibility):'unknown')+',opacity:'+(style?clean(style.opacity):'unknown')+',muted:'+video.muted+',volume:'+clean(video.volume)+',autoplay:'+video.autoplay+',controls:'+video.controls+',preload:'+clean(video.preload)+',playsinlineAttr:'+video.hasAttribute('playsinline')+',webkitPlaysinlineAttr:'+video.hasAttribute('webkit-playsinline')+',playsInlineProperty:'+(typeof video.playsInline==='undefined'?'undefined':clean(video.playsInline))+',webkitSupportsFullscreen:'+(typeof video.webkitSupportsFullscreen==='undefined'?'undefined':clean(video.webkitSupportsFullscreen))+',webkitDisplayingFullscreen:'+(typeof video.webkitDisplayingFullscreen==='undefined'?'undefined':clean(video.webkitDisplayingFullscreen))+',sources:'+sources.length+',types:'+sourceTypes.join('/')+'}');var ancestor=video;for(var k=0;k<6&&ancestor;k++,ancestor=ancestor.parentElement){var description=nodeDescription(ancestor,k);if(description)values.push('v'+i+description);}}var errorNode=document.querySelector('.ytp-error-content-wrap,.ytp-error,.player-error-message-renderer,.yt-player-error-message-renderer');if(errorNode)values.push('playerError='+clean((errorNode.innerText||errorNode.textContent||'').slice(0,256)));return values.join('|');})()"];
        LIBDiagnosticLogBoundedInternal(0x40, @"page-media-state", 0x40,
            @"stage=%lu scheme=%@ state=%@ uiBlocked=0", (unsigned long)stage,
            LIBDiagnosticURLScheme(currentURL), LIBDiagnosticSingleLineString(state, 0x2000));
    });
}

- (void)logScrollReturnProbeStateOnMainThread:(id)stageNumber
{
    if (![LIBDiagnostics isCategoryEnabled:1] || ![self isRepositoryWebKitAvailable]) {
        return;
    }
    unsigned int stageValue = (unsigned int)[stageNumber unsignedIntegerValue];
    CGPoint offset = [_scrollView contentOffset];
    CGRect visible = _documentVisibleRect;
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        NSString *state = [webView stringByEvaluatingJavaScriptFromString:@"(function(){function clean(value){try{return String(value).replace(/[\\r\\n|]/g,' ');}catch(e){return 'exception';}}function clip(value,limit){value=clean(value);return value.length>limit?value.slice(0,limit):value;}function describe(node){if(!node)return 'none';try{var rect=node.getBoundingClientRect();var style=window.getComputedStyle?window.getComputedStyle(node):null;var source='';if(node.currentSrc||node.src)source=clip(node.currentSrc||node.src,192);else if(node.getAttribute)source=clip(node.getAttribute('src')||'',192);return '{tag:'+clip(node.tagName||'node',24)+',id:'+clip(node.id||'',64)+',class:'+clip(node.className||'',160)+',rect:'+clean(rect.left)+','+clean(rect.top)+' '+clean(rect.width)+'x'+clean(rect.height)+',position:'+(style?clean(style.position):'unknown')+',top:'+(style?clean(style.top):'unknown')+',transform:'+(style?clip(style.transform||style.webkitTransform||'none',160):'unknown')+',display:'+(style?clean(style.display):'unknown')+',visibility:'+(style?clean(style.visibility):'unknown')+',opacity:'+(style?clean(style.opacity):'unknown')+',pointer:'+(style?clean(style.pointerEvents):'unknown')+',overflow:'+(style?clean(style.overflow):'unknown')+',background:'+(style?clean(style.backgroundColor):'unknown')+',backgroundImage:'+(style?clip(style.backgroundImage||'none',192):'unknown')+',src:'+source+'}';}catch(e){return 'describe-exception';}}function collect(root,out,seen){if(!root||seen.count>=3000||out.length>=16)return;var nodes;try{nodes=root.querySelectorAll?root.querySelectorAll('*'):[];}catch(e){return;}for(var i=0;i<nodes.length&&seen.count<3000&&out.length<16;i++){var node=nodes[i];seen.count++;try{var rect=node.getBoundingClientRect();if(rect.width*rect.height>=4096&&rect.right>0&&rect.bottom>0&&rect.left<window.innerWidth&&rect.top<window.innerHeight){var style=window.getComputedStyle?window.getComputedStyle(node):null;if(!style||style.display!=='none'&&style.visibility!=='hidden')out.push(describe(node));}if(node.shadowRoot)collect(node.shadowRoot,out,seen);}catch(e){}}}var x=Math.max(1,Math.floor(window.innerWidth/2));var height=Math.max(1,window.innerHeight);var y1=1;var y2=Math.min(60,height-1);var yMid=Math.max(1,Math.floor(height/2));var yBottom=Math.max(1,height-2);var surfaces=[];collect(document,surfaces,{count:0});var rootStyle=window.getComputedStyle?window.getComputedStyle(document.documentElement):null;var bodyStyle=document.body&&window.getComputedStyle?window.getComputedStyle(document.body):null;return 'pageOffset='+clean(window.pageXOffset)+','+clean(window.pageYOffset)+'|viewport='+clean(window.innerWidth)+'x'+clean(window.innerHeight)+'|documentHeight='+clean(document.documentElement.scrollHeight)+'|rootBackground='+(rootStyle?clean(rootStyle.backgroundColor):'unknown')+'|bodyBackground='+(bodyStyle?clean(bodyStyle.backgroundColor):'unknown')+'|top='+describe(document.elementFromPoint(x,y1))+'|belowTop='+describe(document.elementFromPoint(x,y2))+'|middle='+describe(document.elementFromPoint(x,yMid))+'|bottom='+describe(document.elementFromPoint(x,yBottom))+'|surfaces='+surfaces.join(',');})()"];
        LIBDiagnosticLogInternal(1, @"scroll-return-probe-state",
            @"stage=%lu rawUIKit=(%.2f,%.2f) exposed=(%.2f,%.2f %.2fx%.2f) state=%@ uiBlocked=0",
            (unsigned long)stageValue, (double)offset.x, (double)offset.y,
            (double)visible.origin.x, (double)visible.origin.y,
            (double)visible.size.width, (double)visible.size.height,
            LIBDiagnosticSingleLineString(state, 0x2000));
    });
    if (stageValue == 5 && _scrollReturnProbeActive) {
        _scrollReturnProbeActive = NO;
        _scrollingByUser = NO;
        [self synchronizeScrollGeometryForUserScroll:YES];
        [self finishScrollingInteraction];
    }
}

- (void)installLongFeedProbeObserverOnMainThread:(id)unused
{
    if (![LIBDiagnostics isCategoryEnabled:1] || ![self isRepositoryWebKitAvailable]) {
        return;
    }
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        NSString *result = [webView stringByEvaluatingJavaScriptFromString:@"(function(){function clean(value){try{return String(value).replace(/[\\r\\n|]/g,' ');}catch(e){return 'exception';}}function rect(value){return value?clean(value.left)+','+clean(value.top)+' '+clean(value.width)+'x'+clean(value.height):'none';}var feedPartial=document.querySelector('faceplate-partial[src*=\"community-more-posts\"],faceplate-partial[src*=\"more-posts\"]');if(!window.__legacyIOSFeedViewportProbeInstalled){window.__legacyIOSFeedViewportProbeInstalled=true;window.__legacyIOSFeedScrollCount=0;window.addEventListener('scroll',function(){window.__legacyIOSFeedScrollCount++;},false);window.__legacyIOSFeedIntersection='installed';if(feedPartial&&window.IntersectionObserver){window.__legacyIOSFeedObserver=new IntersectionObserver(function(entries){var entry=entries[entries.length-1],count=(window.__legacyIOSFeedIntersectionCount||0)+1;window.__legacyIOSFeedIntersection='callbacks:'+count+',intersecting:'+entry.isIntersecting+',ratio:'+clean(entry.intersectionRatio)+',target:'+rect(entry.boundingClientRect)+',root:'+rect(entry.rootBounds)+',intersection:'+rect(entry.intersectionRect);window.__legacyIOSFeedIntersectionCount=count;},{threshold:[0,0.01,0.5]});window.__legacyIOSFeedObserver.observe(feedPartial);}}return 'feedPartial='+(feedPartial?'present':'missing')+' observer='+(window.IntersectionObserver?'present':'missing')+' state='+clean(window.__legacyIOSFeedIntersection||'none');})()"];
        LIBDiagnosticLogInternal(1, @"long-feed-probe-observer-install",
            @"result=%@ uiBlocked=0", LIBDiagnosticSingleLineString(result, 0x400));
    });
}

- (void)logLongFeedProbeStateOnMainThread:(id)stepNumber
{
    if (![LIBDiagnostics isCategoryEnabled:1] || ![self isRepositoryWebKitAvailable]) {
        return;
    }
    unsigned int step = (unsigned int)[stepNumber unsignedIntegerValue];
    CGPoint offset = [_scrollView contentOffset];
    CGRect visible = _documentVisibleRect;
    CGSize document = _documentSize;
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        NSString *state = [webView stringByEvaluatingJavaScriptFromString:@"(function(){function clean(value){try{return String(value).replace(/[\\r\\n|]/g,' ');}catch(e){return 'exception';}}function clip(value,limit){value=clean(value);return value.length>limit?value.slice(0,limit):value;}function describe(node){if(!node)return 'none';try{var rect=node.getBoundingClientRect();var style=window.getComputedStyle?window.getComputedStyle(node):null;return '{tag:'+clip(node.tagName||'node',24)+',id:'+clip(node.id||'',64)+',class:'+clip(node.className||'',128)+',rect:'+clean(rect.left)+','+clean(rect.top)+' '+clean(rect.width)+'x'+clean(rect.height)+',position:'+(style?clean(style.position):'unknown')+',top:'+(style?clean(style.top):'unknown')+',display:'+(style?clean(style.display):'unknown')+',visibility:'+(style?clean(style.visibility):'unknown')+',opacity:'+(style?clean(style.opacity):'unknown')+',transform:'+(style?clip(style.transform||style.webkitTransform||'none',96):'unknown')+'}';}catch(e){return 'describe-exception';}}function observerRect(rect){return rect?clean(rect.left)+','+clean(rect.top)+' '+clean(rect.width)+'x'+clean(rect.height):'none';}function endpoint(value){if(!value)return '';try{var a=document.createElement('a');a.href=value;return clip(a.hostname+a.pathname+a.search,512);}catch(e){return 'invalid';}}var images=document.images||[],loaded=0,blank=0;for(var i=0;i<images.length;i++){if(images[i].complete&&images[i].naturalWidth)loaded++;if(!images[i].currentSrc&&!images[i].src)blank++;}var posts=document.querySelectorAll('article,[data-testid=post-container],shreddit-post,.Post,.thing');var partials=document.querySelectorAll('faceplate-partial'),partialState=[],lazyPartialState=[];for(var p=Math.max(0,partials.length-4);p<partials.length;p++){var partial=partials[p];partialState.push('{src:'+endpoint(partial.getAttribute('src'))+',loading:'+clip(partial.getAttribute('loading')||'',24)+',state:'+clip(partial.getAttribute('state')||'',32)+',text:'+clip(partial.textContent||'',96)+'}');}for(var lp=0;lp<partials.length;lp++){var lazyPartial=partials[lp],lazySource=lazyPartial.getAttribute('src')||'',lazyLoading=lazyPartial.getAttribute('loading')||'',lazyAction=lazyPartial.getAttribute('action')||'';if(lazyLoading==='lazy'||lazyAction||/community-more-posts|more-posts|pagination|cursor/i.test(lazySource)){lazyPartialState.push('{index:'+lp+',src:'+endpoint(lazySource)+',loading:'+clip(lazyLoading,24)+',action:'+clip(lazyAction,96)+',state:'+clip(lazyPartial.getAttribute('state')||'',32)+',loaded:'+clip(lazyPartial.getAttribute('loaded')||'',16)+',text:'+clip(lazyPartial.textContent||'',96)+'}');}}var feedPartial=document.querySelector('faceplate-partial[src*=\"community-more-posts\"],faceplate-partial[src*=\"more-posts\"]');if(!window.__legacyIOSFeedViewportProbeInstalled){window.__legacyIOSFeedViewportProbeInstalled=true;window.__legacyIOSFeedScrollCount=0;window.addEventListener('scroll',function(){window.__legacyIOSFeedScrollCount++;},false);window.__legacyIOSFeedIntersection='installed';if(feedPartial&&window.IntersectionObserver){window.__legacyIOSFeedObserver=new IntersectionObserver(function(entries){var entry=entries[entries.length-1];window.__legacyIOSFeedIntersection='callbacks:'+((window.__legacyIOSFeedIntersectionCount||0)+1)+',intersecting:'+entry.isIntersecting+',ratio:'+clean(entry.intersectionRatio)+',target:'+observerRect(entry.boundingClientRect)+',root:'+observerRect(entry.rootBounds)+',intersection:'+observerRect(entry.intersectionRect);window.__legacyIOSFeedIntersectionCount=(window.__legacyIOSFeedIntersectionCount||0)+1;},{threshold:[0,0.01,0.5]});window.__legacyIOSFeedObserver.observe(feedPartial);}}var resourceState=[];try{var entries=window.performance&&performance.getEntriesByType?performance.getEntriesByType('resource'):[];for(var r=Math.max(0,entries.length-20);r<entries.length;r++){if(String(entries[r].name).indexOf('reddit')>=0)resourceState.push(endpoint(entries[r].name));}}catch(e){resourceState.push('exception');}var alertNode=document.querySelector('faceplate-alert,[role=alert]');var x=Math.max(1,Math.floor(window.innerWidth/2)),right=Math.max(1,window.innerWidth-24),y=Math.min(100,Math.max(1,window.innerHeight-1));var headerNodes=document.querySelectorAll('header,[role=banner],shreddit-header,reddit-header-large,[data-testid*=header]'),headerState=[];for(var h=0;h<Math.min(headerNodes.length,8);h++)headerState.push(describe(headerNodes[h]));return 'pageOffset='+clean(window.pageXOffset)+','+clean(window.pageYOffset)+'|viewport='+clean(window.innerWidth)+'x'+clean(window.innerHeight)+'|top='+describe(document.elementFromPoint(x,1))+'|belowTop='+describe(document.elementFromPoint(x,60))+'|right='+describe(document.elementFromPoint(right,y))+'|headers='+headerState.join(',')+'|documentHeight='+clean(Math.max(document.documentElement.scrollHeight,document.body?document.body.scrollHeight:0))+'|posts='+posts.length+'|images='+images.length+'|imagesLoaded='+loaded+'|imagesBlank='+blank+'|probeIntersection='+clip(window.__legacyIOSFeedIntersection||'',512)+'|probeScrollEvents='+(window.__legacyIOSFeedScrollCount||0)+'|feedPartial='+describe(feedPartial)+'|feedParent='+describe(feedPartial&&feedPartial.parentElement)+'|feedMarkup='+clip(feedPartial&&feedPartial.outerHTML||'',768)+'|partials='+partials.length+'|partialState='+partialState.join(',')+'|lazyPartials='+lazyPartialState.join(',')+'|recentResources='+resourceState.slice(-8).join(',')+'|alert='+clip(alertNode?alertNode.textContent:'',160);})()"];
        LIBDiagnosticLogInternal(1, @"long-feed-probe-state",
            @"step=%lu rawUIKit=(%.2f,%.2f) exposed=(%.2f,%.2f %.2fx%.2f) document=(%.2fx%.2f) state=%@ uiBlocked=0",
            (unsigned long)step, (double)offset.x, (double)offset.y,
            (double)visible.origin.x, (double)visible.origin.y,
            (double)visible.size.width, (double)visible.size.height,
            (double)document.width, (double)document.height,
            LIBDiagnosticSingleLineString(state, 0x1800));
    });
}

- (void)startLongFeedProbeOnMainThread:(id)unused
{
    if (_loading || _longFeedProbeActive) {
        return;
    }
    CGFloat zoom = [_scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    CGRect scrollBounds = [_scrollView bounds];
    CGFloat maximumOffset = _documentSize.height * zoom - scrollBounds.size.height;
    if (maximumOffset < 0.0f) {
        maximumOffset = 0.0f;
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogInternal(1, @"long-feed-probe-start",
            @"maximumOffsetY=%.2f document=(%.2fx%.2f) zoom=%.4f", (double)maximumOffset,
            (double)_documentSize.width, (double)_documentSize.height, (double)zoom);
    }
    if (maximumOffset >= 200.0) {
        _longFeedProbeActive = YES;
        [self installLongFeedProbeObserverOnMainThread:nil];
        [self advanceLongFeedProbeOnMainThread:[NSNumber numberWithUnsignedInteger:0]];
    }
}

- (void)advanceLongFeedProbeOnMainThread:(id)stepNumber
{
    if (!_longFeedProbeActive) {
        return;
    }
    unsigned int step = (unsigned int)[stepNumber unsignedIntegerValue];
    if (_loading || step >= 150) {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            CGPoint offset = [_scrollView contentOffset];
            LIBDiagnosticLogInternal(1, @"long-feed-probe-finish",
                @"step=%lu loading=%d document=(%.2fx%.2f) rawUIKit=(%.2f,%.2f)",
                (unsigned long)step, (int)_loading, (double)_documentSize.width,
                (double)_documentSize.height, (double)offset.x, (double)offset.y);
        }
        _longFeedProbeActive = NO;
        _scrollingByUser = NO;
        [self synchronizeScrollGeometryForUserScroll:NO];
        [self finishScrollingInteraction];
        [self performSelector:@selector(logLongFeedProbeStateOnMainThread:)
                   withObject:stepNumber
                   afterDelay:1.0];
        return;
    }
    if (_scrollGeometryEngineFlushPending && _pendingScrollGeometryInputCount >= 4) {
        double age = 0.0;
        if (_scrollGeometryEngineFlushEnqueueTime != 0.0) {
            age = CACurrentMediaTime() - _scrollGeometryEngineFlushEnqueueTime;
        }
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogRateLimitedInternal(1, @"long-feed-probe-backend-dwell", 4,
                @"step=%lu backendAgeSeconds=%.3f pendingInputs=%lu delaySeconds=0.5 uiBlocked=0",
                (unsigned long)step, age, (unsigned long)_pendingScrollGeometryInputCount);
        }
        [self performSelector:@selector(advanceLongFeedProbeOnMainThread:)
                   withObject:stepNumber
                   afterDelay:0.5];
        return;
    }

    CGFloat zoom = [_scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    CGRect scrollBounds = [_scrollView bounds];
    CGFloat maximumY = _documentSize.height * zoom - scrollBounds.size.height;
    if (maximumY < 0.0f) {
        maximumY = 0.0f;
    }
    CGFloat currentY = [_scrollView contentOffset].y;
    BOOL reverse = step != 0 && step % 12 == 0;
    CGFloat factor = reverse ? -0.55 : 1.35;
    CGFloat targetY = currentY + scrollBounds.size.height * factor;
    if (targetY > maximumY) {
        targetY = maximumY;
    }
    if (targetY < 0.0f) {
        targetY = 0.0f;
    }
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogInternal(1, @"long-feed-probe-step",
            @"step=%lu previousY=%.2f targetY=%.2f maximumY=%.2f documentHeight=%.2f viewportHeight=%.2f reverse=%d",
            (unsigned long)step, (double)currentY, (double)targetY, (double)maximumY,
            (double)_documentSize.height, (double)scrollBounds.size.height, (int)reverse);
    }
    if (reverse || fabs(targetY - currentY) >= 0.5) {
        [self scrollViewWillBeginDragging:_scrollView];
        CGPoint offset = [_scrollView contentOffset];
        [_scrollView setContentOffset:CGPointMake(offset.x, targetY) animated:YES];
        [self performSelector:@selector(finishLongFeedProbeStepOnMainThread:)
                   withObject:stepNumber
                   afterDelay:0.62];
        [self performSelector:@selector(advanceLongFeedProbeOnMainThread:)
                   withObject:[NSNumber numberWithUnsignedInteger:step + 1]
                   afterDelay:0.8];
    } else {
        if ([LIBDiagnostics isCategoryEnabled:1]) {
            LIBDiagnosticLogInternal(1, @"long-feed-probe-dwell",
                @"step=%lu rawUIKitY=%.2f maximumY=%.2f delaySeconds=1.5 pageActivityPaused=0",
                (unsigned long)step, (double)currentY, (double)maximumY);
        }
        if (step % 5 == 0) {
            [self memoryPressureTimerFired:_memoryPressureTimer];
        }
        [self performSelector:@selector(advanceLongFeedProbeOnMainThread:)
                   withObject:[NSNumber numberWithUnsignedInteger:step + 1]
                   afterDelay:1.5];
    }
}

- (void)finishLongFeedProbeStepOnMainThread:(id)stepNumber
{
    if (!_longFeedProbeActive) {
        return;
    }
    _scrollingByUser = NO;
    [self synchronizeScrollGeometryForUserScroll:YES];
    [self finishScrollingInteraction];
    if ([stepNumber unsignedIntegerValue] % 5 == 0) {
        [self memoryPressureTimerFired:_memoryPressureTimer];
    }
}

- (void)startScrollReturnProbeOnMainThread:(id)unused
{
    CGFloat zoom = [_scrollView zoomScale];
    if (zoom < 0.25f) {
        zoom = 0.25f;
    }
    CGRect scrollBounds = [_scrollView bounds];
    CGFloat maximumOffset = _documentSize.height * zoom - scrollBounds.size.height;
    if (maximumOffset < 0.0f) {
        maximumOffset = 0.0f;
    }
    CGFloat targetOffset = maximumOffset < 1600.0f * zoom ? maximumOffset : 1600.0f * zoom;
    if ([LIBDiagnostics isCategoryEnabled:1]) {
        LIBDiagnosticLogInternal(1, @"scroll-return-probe-start",
            @"maximumOffsetY=%.2f targetOffsetY=%.2f zoom=%.4f loading=%d",
            (double)maximumOffset, (double)targetOffset, (double)zoom, (int)_loading);
    }
    if (_loading || targetOffset < 200.0) {
        return;
    }
    _scrollReturnProbeActive = YES;
    [self scrollViewWillBeginDragging:_scrollView];
    [self logScrollReturnProbeStateOnMainThread:[NSNumber numberWithUnsignedInteger:0]];
    CGPoint offset = [_scrollView contentOffset];
    [_scrollView setContentOffset:CGPointMake(offset.x, targetOffset) animated:YES];
    [self performSelector:@selector(logScrollReturnProbeStateOnMainThread:)
               withObject:[NSNumber numberWithUnsignedInteger:1]
               afterDelay:1.0];
    [self performSelector:@selector(returnScrollProbeToTopOnMainThread:)
               withObject:nil
               afterDelay:5.0];
}

- (void)returnScrollProbeToTopOnMainThread:(id)unused
{
    [self logScrollReturnProbeStateOnMainThread:[NSNumber numberWithUnsignedInteger:2]];
    CGPoint offset = [_scrollView contentOffset];
    [_scrollView setContentOffset:CGPointMake(offset.x, 0.0f) animated:YES];
    [self performSelector:@selector(logScrollReturnProbeStateOnMainThread:)
               withObject:[NSNumber numberWithUnsignedInteger:3]
               afterDelay:0.1];
    [self performSelector:@selector(logScrollReturnProbeStateOnMainThread:)
               withObject:[NSNumber numberWithUnsignedInteger:4]
               afterDelay:0.35];
    [self performSelector:@selector(logScrollReturnProbeStateOnMainThread:)
               withObject:[NSNumber numberWithUnsignedInteger:5]
               afterDelay:1.0];
}

- (void)setEstimatedProgressOnMainThread:(id)progressNumber
{
    float progress = [progressNumber floatValue];
    if (progress > 1.0f) {
        progress = 1.0f;
    }
    if (progress < 0.0f) {
        progress = 0.0f;
    }
    _estimatedProgress = progress;
    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogRateLimitedInternal(0x40, @"progress", 8,
            @"scheme=%@ progress=%.4f", LIBDiagnosticURLScheme(_currentURL),
            (double)_estimatedProgress);
    }
    if ([_delegate respondsToSelector:@selector(page:didUpdateEstimatedProgress:)]) {
        [_delegate page:self didUpdateEstimatedProgress:_estimatedProgress];
    }
}

- (void)notifyDownloadRequestedOnMainThread:(id)download
{
    NSURL *url = [download objectForKey:@"URL"];
    NSString *filename = [download objectForKey:@"Filename"];
    if ([_delegate respondsToSelector:@selector(page:didRequestDownloadURL:suggestedFilename:)]) {
        [_delegate page:self didRequestDownloadURL:url suggestedFilename:filename];
    }
}

- (void)openLinkInNewTab:(NSURL *)url
{
    if ([_delegate respondsToSelector:@selector(page:didRequestNewTabForURL:)]) {
        [_delegate page:self didRequestNewTabForURL:url];
    }
}

- (void)notifyTitleChangedOnMainThread:(id)title
{
    NSString *effectiveTitle = [title length] != 0 ? title : @"Untitled";
    if ([_title isEqualToString:effectiveTitle]) {
        return;
    }
    [_title release];
    _title = [effectiveTitle copy];
    if ([[_currentURL absoluteString] isEqualToString:@"about:lightkit-smoke"]) {
        if ([_title hasPrefix:@"PASS"]) {
            LWKRuntimeMetricsRecordCheckpoint(11);
        }
        NSLog(@"[WebKitLegacy] smoke test title: %@", _title);
    }
    if ([_delegate respondsToSelector:@selector(page:didChangeTitle:)]) {
        [_delegate page:self didChangeTitle:_title];
    }
}

- (void)notifyLoadStartedOnMainThread:(id)unused
{
    [NSObject cancelPreviousPerformRequestsWithTarget:self];
    _pageActivityDeferralGraceDeadline = 0.0;
    _pageActivityDeferralMinimumGraceDeadline = 0.0;
    _pageActivityGraceUpdateScheduled = NO;
    [self setPageActivityDeferredForMemoryPressure:NO];
    _scrollGeometryUpdateScheduled = NO;
    _scrollGeometryEngineFlushGeneration++;
    _scrollGeometryEngineFlushPending = NO;
    _scrollGeometryEngineFlushEnqueueTime = 0.0;
    _scrollGeometryTerminationAttemptCount = 0;
    _scrollTilingModeActive = NO;
    _viewportObserverSynchronizationDeferred = NO;
    _layoutViewportRect = CGRectZero;
    _pendingScrollGeometryInputCount = 0;
    _pendingWebGeometryWrite = NO;
    _pendingScreenGeometryWrite = NO;
    _pendingTileScaleWrite = NO;
    _pendingTilingDirectionWrite = NO;
    _nativeOverflowScrollUpdateGeneration++;
    [_pendingNativeOverflowScrollUpdates removeAllObjects];
    [_nativeOverflowScrollUpdatesInFlight removeAllObjects];
    _navigationStateRefreshGeneration++;
    _navigationStateRefreshPending = NO;
    _navigationStateRefreshAgain = NO;
    if (_scrollReturnProbeActive) {
        _scrollReturnProbeActive = NO;
        _scrollingByUser = NO;
        [self setFastImageScalingMode:NO];
    }
    if (_longFeedProbeActive) {
        _longFeedProbeActive = NO;
        _scrollingByUser = NO;
        [self setFastImageScalingMode:NO];
    }

    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogInternal(0x40, @"load-start-main",
            @"scheme=%@ alreadyLoading=%d bundled=%d", LIBDiagnosticURLScheme(_currentURL),
            (int)_loading, (int)_loadingBundledPage);
    }
    [_textInteractionController navigationDidStart];
    [self resetDocumentGeometryOnMainThread:nil];

    if ([self isRepositoryWebKitAvailable]) {
        CGSize viewport = [_scrollView bounds].size;
        if (viewport.width > 0.0f && viewport.height > 0.0f) {
            _pendingWebGeometryWrite = YES;
            _pendingScreenGeometryWrite = YES;
            _pendingScrollGeometryInputCount++;
            [self schedulePendingScrollGeometryUpdate];
            if ([LIBDiagnostics isCategoryEnabled:8]) {
                CGSize documentBounds = [_documentHostView bounds].size;
                LIBDiagnosticLogBoundedInternal(8, @"navigation-geometry-reschedule", 0x40,
                    @"viewport=(%.2fx%.2f) document=(%.2fx%.2f) webGeometryWrite=1 screenWrite=1",
                    (double)viewport.width, (double)viewport.height,
                    (double)documentBounds.width, (double)documentBounds.height);
            }
        }
    }

    if (!_loading) {
        _loadingBundledPage = NO;
        _loading = YES;
        _estimatedProgress = 0.05f;
        if ([_delegate respondsToSelector:@selector(page:didStartLoadingURL:)]) {
            [_delegate page:self didStartLoadingURL:_currentURL];
        }
    }
    [self refreshNavigationStateOnMainThread:nil];
}

- (void)refreshNavigationStateOnMainThread:(id)unused
{
    if (![self isRepositoryWebKitAvailable]) {
        return;
    }
    if (_navigationStateRefreshPending) {
        _navigationStateRefreshAgain = YES;
        return;
    }
    _navigationStateRefreshPending = YES;
    unsigned int generation = _navigationStateRefreshGeneration;
    LegacyIOSWebView *webView = _webView;
    LIBRunOnRepositoryWebThread(self, ^{
        NSDictionary *state = [[NSDictionary alloc] initWithObjectsAndKeys:
            [NSNumber numberWithUnsignedInteger:generation], @"generation",
            [NSNumber numberWithBool:[webView canGoBack]], @"canGoBack",
            [NSNumber numberWithBool:[webView canGoForward]], @"canGoForward",
            [webView mainFrameURL] != nil ? [webView mainFrameURL] : @"", @"frameURL",
            [webView mainFrameTitle] != nil ? [webView mainFrameTitle] : @"", @"frameTitle",
            nil];
        [self performSelectorOnMainThread:@selector(applyNavigationStateOnMainThread:)
                               withObject:state
                            waitUntilDone:NO];
        [state release];
    });
}

- (void)applyNavigationStateOnMainThread:(id)state
{
    unsigned int generation = (unsigned int)[[state objectForKey:@"generation"] unsignedIntegerValue];
    if (generation != _navigationStateRefreshGeneration) {
        return;
    }
    _navigationStateRefreshPending = NO;
    if (![self isRepositoryWebKitAvailable]) {
        return;
    }

    BOOL logging = [LIBDiagnostics isCategoryEnabled:0x40];
    NSString *previousURLString = nil;
    NSString *previousScheme = nil;
    if (logging) {
        previousURLString = [[[_currentURL absoluteString] copy] autorelease];
        previousScheme = [[LIBDiagnosticURLScheme(_currentURL) copy] autorelease];
    }

    _canGoBack = [[state objectForKey:@"canGoBack"] boolValue];
    _canGoForward = [[state objectForKey:@"canGoForward"] boolValue];

    NSString *frameURL = [state objectForKey:@"frameURL"];
    if ([frameURL hasPrefix:@"http://lightkit-smoke.invalid/"]) {
        [_currentURL release];
        _currentURL = [[NSURL URLWithString:@"about:lightkit-smoke"] retain];
    } else if ([frameURL hasPrefix:@"http://lightkit-start.invalid/"]) {
        [_currentURL release];
        _currentURL = [[NSURL URLWithString:@"about:lightkit"] retain];
    } else if ([frameURL length] != 0 && !_loadingBundledPage) {
        NSURL *url = [NSURL URLWithString:frameURL];
        if (url != nil) {
            [_currentURL release];
            _currentURL = [url retain];
        }
    }

    NSString *frameTitle = [state objectForKey:@"frameTitle"];
    if ([frameTitle length] != 0) {
        [self notifyTitleChangedOnMainThread:frameTitle];
    }

    if (logging) {
        BOOL urlChanged = NO;
        NSString *currentURLString = [_currentURL absoluteString];
        if (previousURLString != nil || currentURLString != nil) {
            urlChanged = ![previousURLString isEqualToString:currentURLString];
        }
        if ([LIBDiagnostics isCategoryEnabled:0x40]) {
            LIBDiagnosticLogBoundedInternal(0x40, @"navigation-state", 0x200,
                @"previousScheme=%@ scheme=%@ urlChanged=%d inferredRedirect=%d loading=%d bundled=%d canBack=%d canForward=%d",
                previousScheme, LIBDiagnosticURLScheme(_currentURL), (int)urlChanged,
                (int)(urlChanged && _loading), (int)_loading, (int)_loadingBundledPage,
                (int)_canGoBack, (int)_canGoForward);
        }
    }

    if ([_delegate respondsToSelector:@selector(pageDidChangeNavigationState:)]) {
        [_delegate pageDidChangeNavigationState:self];
    }
    if (_navigationStateRefreshAgain) {
        _navigationStateRefreshAgain = NO;
        [self refreshNavigationStateOnMainThread:nil];
    }
}

- (void)notifyLoadFinishedOnMainThread:(id)unused
{
    if (!_loading) {
        return;
    }
    _loading = NO;
    _estimatedProgress = 1.0f;
    [self beginPageActivityDeferralGracePeriod:6.0];
    [self updatePageActivityDeferralForMemoryPressure];
    [self refreshNavigationStateOnMainThread:nil];
    _loadingBundledPage = NO;

    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogInternal(0x40, @"load-finish-main",
            @"scheme=%@ status=finished progress=%.4f", LIBDiagnosticURLScheme(_currentURL),
            (double)_estimatedProgress);
    }
    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        [self performSelector:@selector(logPageMediaStateOnMainThread:)
                   withObject:[NSNumber numberWithUnsignedInteger:1]
                   afterDelay:1.0];
        [self performSelector:@selector(logPageMediaStateOnMainThread:)
                   withObject:[NSNumber numberWithUnsignedInteger:3]
                   afterDelay:3.0];
        [self performSelector:@selector(logPageMediaStateOnMainThread:)
                   withObject:[NSNumber numberWithUnsignedInteger:10]
                   afterDelay:10.0];
    }
    if ([LIBDiagnostics isCategoryEnabled:1] &&
        [[NSUserDefaults standardUserDefaults] boolForKey:@"WEBKIT_LEGACY_IOS_SCROLL_RETURN_PROBE"]) {
        [self performSelector:@selector(startScrollReturnProbeOnMainThread:)
                   withObject:nil
                   afterDelay:15.0];
    }
    if ([LIBDiagnostics isCategoryEnabled:1] &&
        [[NSUserDefaults standardUserDefaults] boolForKey:@"WEBKIT_LEGACY_IOS_LONG_FEED_PROBE"]) {
        [self performSelector:@selector(startLongFeedProbeOnMainThread:)
                   withObject:nil
                   afterDelay:15.0];
    }
    LWKRuntimeMetricsRecordCheckpoint(10);
    NSLog(@"[WebKitLegacy] finished loading %@", _currentURL);
    if ([_delegate respondsToSelector:@selector(page:didUpdateEstimatedProgress:)]) {
        [_delegate page:self didUpdateEstimatedProgress:_estimatedProgress];
    }
    if ([_delegate respondsToSelector:@selector(page:didFinishLoadingURL:)]) {
        [_delegate page:self didFinishLoadingURL:_currentURL];
    }
}

- (void)notifyLoadFailedOnMainThread:(id)error
{
    if (!_loading) {
        return;
    }
    _loading = NO;
    _loadingBundledPage = NO;
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(updatePageActivityDeferralAfterDelayOnMainThread:)
                                               object:nil];
    _pageActivityDeferralGraceDeadline = 0.0;
    _pageActivityDeferralMinimumGraceDeadline = 0.0;
    _pageActivityGraceUpdateScheduled = NO;
    _estimatedProgress = 0.0f;
    [self updatePageActivityDeferralForMemoryPressure];
    [self refreshNavigationStateOnMainThread:nil];
    if ([LIBDiagnostics isCategoryEnabled:0x40]) {
        LIBDiagnosticLogInternal(0x40, @"load-error-main",
            @"scheme=%@ errorDomain=%@ errorCode=%ld progress=%.4f",
            LIBDiagnosticURLScheme(_currentURL), [(NSError *)error domain],
            (long)[(NSError *)error code], (double)_estimatedProgress);
    }
    NSLog(@"[WebKitLegacy] failed loading %@: %@", _currentURL, error);
    if ([_delegate respondsToSelector:@selector(page:didFailLoadingURL:error:)]) {
        [_delegate page:self didFailLoadingURL:_currentURL error:error];
    }
}

- (BOOL)automationTapAtViewportPoint:(CGPoint)point
{
    if (![self isRepositoryWebKitAvailable]) {
        return NO;
    }
    if (!CGRectContainsPoint([self bounds], point)) {
        return NO;
    }
    CGPoint documentPoint = [_documentHostView convertPoint:point fromView:self];
    double timestamp = CACurrentMediaTime();
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"automation-tap", 0x100,
            @"viewport=(%.2f,%.2f) document=(%.2f,%.2f) zoom=%.4f",
            (double)point.x, (double)point.y, (double)documentPoint.x,
            (double)documentPoint.y, (double)[_scrollView zoomScale]);
    }
    [self enqueueMouseEventType:0 timeStamp:timestamp location:documentPoint];
    [self enqueueMouseEventType:1 timeStamp:timestamp + 0.01 location:documentPoint];
    [_textInteractionController didCompleteTapAtDocumentPoint:documentPoint];
    if (_editableElementFocused && ![self isFirstResponder]) {
        [self becomeFirstResponder];
    }
    return YES;
}

- (id)automationViewportElementMatchingSelector:(NSString *)selector atIndex:(NSUInteger)index{
    if (![self isRepositoryWebKitAvailable] || [selector length] == 0 ||
        [selector length] > 0x400 || index > 0x1000) {
        return nil;
    }
    NSString *script = [NSString stringWithFormat:@"(function(selector,requestedIndex){var nodes;try{nodes=document.querySelectorAll(selector);}catch(e){return 'invalid';}var viewportWidth=window.innerWidth||document.documentElement.clientWidth||0;var viewportHeight=window.innerHeight||document.documentElement.clientHeight||0;var visibleIndex=0;function contains(target,node){while(node){if(node===target)return true;node=node.parentNode;}return false;}for(var i=0;i<nodes.length;i++){var node=nodes[i],rect,style;try{rect=node.getBoundingClientRect();style=window.getComputedStyle?window.getComputedStyle(node):null;}catch(e){continue;}var width=rect.right-rect.left,height=rect.bottom-rect.top;if(!(width>0&&height>0)||style&&(style.display==='none'||style.visibility==='hidden')||rect.right<=0||rect.bottom<=0||rect.left>=viewportWidth||rect.top>=viewportHeight)continue;if(visibleIndex++!==requestedIndex)continue;var left=Math.max(0,rect.left),top=Math.max(0,rect.top),right=Math.min(viewportWidth,rect.right),bottom=Math.min(viewportHeight,rect.bottom);var points=[[(left+right)/2,(top+bottom)/2],[left+Math.min(4,(right-left)/2),top+Math.min(4,(bottom-top)/2)],[right-Math.min(4,(right-left)/2),top+Math.min(4,(bottom-top)/2)]];for(var p=0;p<points.length;p++){var hit=document.elementFromPoint(points[p][0],points[p][1]);if(!contains(node,hit))continue;var tag=String(node.tagName||'node').replace(/[^A-Za-z0-9_-]/g,'').slice(0,32);return ['ok',points[p][0],points[p][1],rect.left,rect.top,width,height,viewportWidth,viewportHeight,tag,i,nodes.length].join('\\t');}return 'obscured\\t'+nodes.length+'\\t'+visibleIndex;}return 'missing\\t'+nodes.length+'\\t'+visibleIndex;})(%@,%lu)", LIBJavaScriptStringLiteral(selector), (unsigned long)index];
    LIBLockRepositoryWebThread();
    NSString *result = [_webView stringByEvaluatingJavaScriptFromString:script];
    NSArray *components = [result componentsSeparatedByString:@"\t"];
    NSString *status = [components count] != 0 ? [components objectAtIndex:0] : @"invalid";

    if (![status isEqualToString:@"ok"] || [components count] != 12) {
        NSString *reason;
        if ([status isEqualToString:@"invalid"]) {
            reason = @"The CSS selector is invalid";
        } else if ([status isEqualToString:@"obscured"]) {
            reason = @"The matching element is obscured";
        } else {
            reason = @"No visible element matched the CSS selector";
        }
        return [NSDictionary dictionaryWithObjectsAndKeys:
            [NSNumber numberWithBool:NO], @"ElementFound",
            reason, @"ElementFailureReason", nil];
    }

    double viewportX = [[components objectAtIndex:1] doubleValue];
    double viewportY = [[components objectAtIndex:2] doubleValue];
    double pageViewportWidth = [[components objectAtIndex:7] doubleValue];
    double pageViewportHeight = [[components objectAtIndex:8] doubleValue];
    CGSize boundsSize = [self bounds].size;
    if (isnan(viewportX) || isnan(viewportY) || pageViewportWidth <= 0.0 ||
        pageViewportHeight <= 0.0 || boundsSize.width <= 0.0 || boundsSize.height <= 0.0) {
        return nil;
    }
    double pointX = viewportX * (double)boundsSize.width / pageViewportWidth;
    double pointY = viewportY * (double)boundsSize.height / pageViewportHeight;
    if (isnan(pointX) || isnan(pointY)) {
        return nil;
    }
    return [NSDictionary dictionaryWithObjectsAndKeys:
        [NSNumber numberWithBool:YES], @"ElementFound",
        [NSNumber numberWithDouble:pointX], @"ElementViewportX",
        [NSNumber numberWithDouble:pointY], @"ElementViewportY",
        [NSNumber numberWithDouble:[[components objectAtIndex:3] doubleValue]], @"ElementLeft",
        [NSNumber numberWithDouble:[[components objectAtIndex:4] doubleValue]], @"ElementTop",
        [NSNumber numberWithDouble:[[components objectAtIndex:5] doubleValue]], @"ElementWidth",
        [NSNumber numberWithDouble:[[components objectAtIndex:6] doubleValue]], @"ElementHeight",
        [NSNumber numberWithDouble:pageViewportWidth], @"PageViewportWidth",
        [NSNumber numberWithDouble:pageViewportHeight], @"PageViewportHeight",
        [components objectAtIndex:9], @"ElementTagName",
        [NSNumber numberWithInteger:[[components objectAtIndex:10] integerValue]], @"ElementDocumentIndex",
        [NSNumber numberWithInteger:[[components objectAtIndex:11] integerValue]], @"ElementMatchCount",
        nil];
}

- (BOOL)automationScrollToDocumentPoint:(CGPoint)point animated:(BOOL)animated
{
    if (![self isRepositoryWebKitAvailable] || isnan(point.x) || isnan(point.y)) {
        return NO;
    }
    return [self applyProgrammaticScrollPoint:point animated:animated];
}

- (BOOL)automationInsertText:(NSString *)text
{
    if (!_editableElementFocused || [text length] == 0 || [text length] > 0x2000) {
        return NO;
    }
    [self insertText:text];
    return YES;
}

- (id)automationState
{
    CGPoint contentOffset = [_scrollView contentOffset];
    CGSize viewport = [_scrollView bounds].size;
    CGSize contentSize = [_scrollView contentSize];
    CGSize documentSize = _documentSize;
    NSMutableDictionary *state = [NSMutableDictionary dictionaryWithObjectsAndKeys:
        [NSNumber numberWithBool:[self isRepositoryWebKitAvailable]], @"EngineAvailable",
        [NSNumber numberWithBool:_loading], @"Loading",
        [NSNumber numberWithFloat:_estimatedProgress], @"EstimatedProgress",
        [NSNumber numberWithFloat:documentSize.width], @"DocumentWidth",
        [NSNumber numberWithFloat:documentSize.height], @"DocumentHeight",
        [NSNumber numberWithFloat:viewport.width], @"ViewportWidth",
        [NSNumber numberWithFloat:viewport.height], @"ViewportHeight",
        [NSNumber numberWithFloat:contentSize.width], @"ContentWidth",
        [NSNumber numberWithFloat:contentSize.height], @"ContentHeight",
        [NSNumber numberWithFloat:contentOffset.x], @"ContentOffsetX",
        [NSNumber numberWithFloat:contentOffset.y], @"ContentOffsetY",
        [NSNumber numberWithFloat:[_scrollView zoomScale]], @"ZoomScale",
        [NSNumber numberWithFloat:[_scrollView minimumZoomScale]], @"MinimumZoomScale",
        [NSNumber numberWithFloat:[_scrollView maximumZoomScale]], @"MaximumZoomScale",
        [NSNumber numberWithBool:[_scrollView alwaysBounceVertical]], @"AlwaysBounceVertical",
        [NSNumber numberWithBool:_editableElementFocused], @"EditableElementFocused",
        nil];
    [state setObject:[NSNumber numberWithUnsignedInt:LIBScrollInvariants]
              forKey:@"BounceWithoutContent"];
    [state setObject:[NSNumber numberWithUnsignedInt:LIBScrollInvariantZoomClamped]
              forKey:@"ZoomClamped"];
    [state setObject:[NSNumber numberWithUnsignedInt:LIBScrollInvariantTapErasedByScroll]
              forKey:@"TapErasedByScroll"];
    [state setObject:[NSNumber numberWithUnsignedInt:LIBScrollInvariantOverflowViewDetached]
              forKey:@"OverflowViewDetached"];
    [state setObject:[NSNumber numberWithUnsignedInt:LIBScrollInvariantOffsetClampLag]
              forKey:@"OffsetClampLag"];
    [state setObject:[NSNumber numberWithUnsignedInt:LIBScrollInvariantTapErasedWhileScrollIdle]
              forKey:@"TapErasedWhileScrollIdle"];
    [state setObject:[NSNumber numberWithFloat:LIBScrollInvariantWorstBounceOverscroll]
              forKey:@"WorstBounceOverscroll"];
    [state setObject:[NSNumber numberWithFloat:LIBScrollInvariantWorstErasedTapTravel]
              forKey:@"WorstErasedTapTravel"];
    [state setObject:[NSNumber numberWithUnsignedInteger:[_nativeOverflowScrollViews count]]
              forKey:@"OverflowScrollViewCount"];
    if ([self isRepositoryWebKitAvailable]) {
        id fixedPositionContent = [_webView _fixedPositionContent];
        if ([fixedPositionContent respondsToSelector:@selector(legacyIOSViewportConstrainedDiagnostics)]) {
            id diagnostics = [fixedPositionContent performSelector:@selector(legacyIOSViewportConstrainedDiagnostics)];
            if (diagnostics != nil) {
                [state addEntriesFromDictionary:diagnostics];
            }
        }
    }
    return state;
}

- (void)dealloc
{
    [NSObject cancelPreviousPerformRequestsWithTarget:self];
    [_memoryPressureTimer invalidate];
    _memoryPressureTimer = nil;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_scrollView setDelegate:nil];
    [(LIBWAKDocumentHostView *)_documentHostView setEventTarget:nil];
    [_textInteractionController invalidate];
    _tapCandidate = nil;
    if (!_repositoryPageDiscarded && (_webView != nil || _wakWindow != nil)) {
        LIBLockRepositoryWebThread();
        if (_webView != nil) {
            [_webView _endLegacyIOSOverflowScroll];
        }
        [self removeAllNativeOverflowScrollViews];
        [self replaceAcceleratedRootLayer:nil];
        if (_webView != nil) {
            [_webView setResourceLoadDelegate:nil];
            [_webView setFrameLoadDelegate:nil];
            [_webView setPolicyDelegate:nil];
            [_webView _setUIKitDelegate:nil];
            [_webView close];
        }
        if (_wakWindow != nil) {
            [_wakWindow setVisible:NO];
            [_wakWindow setRootLayer:nil];
            [_wakWindow close];
        }
    }
    [_acceleratedRootLayer release];
    [_nativeOverflowScrollViews release];
    [_nativeOverflowScrollViewsPendingInsertion release];
    [_nativeOverflowScrollViewsPendingDeletion release];
    [_nativeOverflowScrollViewsInInteraction release];
    [_pendingNativeOverflowScrollUpdates release];
    [_nativeOverflowScrollUpdatesInFlight release];
    [_textInteractionController release];
    [_wakWindow release];
    [_webView release];
    [_documentHostView release];
    [_scrollView release];
    [_unavailableLabel release];
    [_currentURL release];
    [_title release];
    [super dealloc];
}

- (id<LWKPageDelegate>)delegate
{
    return _delegate;
}

- (void)setDelegate:(id<LWKPageDelegate>)delegate
{
    _delegate = delegate;
}

@end
