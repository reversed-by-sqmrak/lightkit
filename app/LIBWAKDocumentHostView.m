// LIBWAKDocumentHostView.
#import "LIBWAKDocumentHostView.h"
#import "LIBWebViewHost.h"

#import <QuartzCore/QuartzCore.h>

@implementation LIBWAKDocumentHostView

- (void)addLegacyOverflowSubview:(id)subview
{
    if (subview == nil) {
        return;
    }
    if (_legacyOverflowSubviews == nil) {
        _legacyOverflowSubviews = [[NSMutableArray alloc] init];
    }
    if (![_legacyOverflowSubviews containsObject:subview]) {
        [_legacyOverflowSubviews addObject:subview];
        [self addSubview:subview];
    }
}

- (void)removeLegacyOverflowSubview:(id)subview
{
    [_legacyOverflowSubviews removeObjectIdenticalTo:subview];
    [subview removeFromSuperview];
}

- (id)legacyOverflowSubviewAtPoint:(CGPoint)point
{
    if ([_legacyOverflowSubviews count] == 0) {
        return nil;
    }
    CALayer *hostLayer = [self layer];
    CALayer *layer = [hostLayer hitTest:point];
    while (layer != nil && layer != hostLayer) {
        id delegate = [layer delegate];
        for (id subview in [_legacyOverflowSubviews reverseObjectEnumerator]) {
            if (subview == delegate) {
                return subview;
            }
        }
        layer = [layer superlayer];
    }
    return nil;
}

- (id)hitTest:(CGPoint)point withEvent:(id)event
{
    UIView *hitView = [self legacyOverflowSubviewAtPoint:point];
    if (hitView != nil && ![hitView isHidden] && [hitView isUserInteractionEnabled] && [hitView alpha] >= 0.01) {
        CGPoint localPoint = [[hitView layer] convertPoint:point fromLayer:[self layer]];
        UIView *result = [hitView hitTest:localPoint withEvent:event];
        if (result == nil) {
            result = hitView;
        }
        return result;
    }
    return [super hitTest:point withEvent:event];
}

- (void)touchesBegan:(id)touches withEvent:(id)event
{
    [_eventTarget touchesBegan:touches withEvent:event];
}

- (void)touchesMoved:(id)touches withEvent:(id)event
{
    [_eventTarget touchesMoved:touches withEvent:event];
}

- (void)touchesEnded:(id)touches withEvent:(id)event
{
    [_eventTarget touchesEnded:touches withEvent:event];
}

- (void)touchesCancelled:(id)touches withEvent:(id)event
{
    [_eventTarget touchesCancelled:touches withEvent:event];
}

- (LIBWebViewHost *)eventTarget
{
    return _eventTarget;
}

- (void)setEventTarget:(LIBWebViewHost *)eventTarget
{
    _eventTarget = eventTarget;
}

- (void)dealloc
{
    [_legacyOverflowSubviews release];
    [super dealloc];
}

@end
