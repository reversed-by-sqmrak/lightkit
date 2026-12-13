// LIBSelectionHandleView.
#import "LIBSelectionHandleView.h"
#import "LIBTextInteractionController.h"
#import "LIBDiagnostics.h"

#import <QuartzCore/QuartzCore.h>

@implementation LIBSelectionHandleView

- (id)initWithOwner:(id)owner representsStart:(BOOL)representsStart
{
    self = [super initWithFrame:CGRectZero];
    if (self != nil) {
        _owner = (LIBTextInteractionController *)owner;
        _representsStart = representsStart;
        _horizontalText = YES;
        _edgeRectInDocument = CGRectZero;
        [self setBackgroundColor:[UIColor clearColor]];
        [self setOpaque:NO];
        [self setHidden:YES];
        [self setMultipleTouchEnabled:NO];
        UIPanGestureRecognizer *recognizer = [[UIPanGestureRecognizer alloc] initWithTarget:_owner action:@selector(handleSelectionPan:)];
        [recognizer setMaximumNumberOfTouches:1];
        [recognizer setMinimumNumberOfTouches:1];
        [self addGestureRecognizer:recognizer];
        [recognizer release];
    }
    return self;
}

- (BOOL)representsStart
{
    return _representsStart;
}

- (void)setEdgeRectInDocument:(CGRect)edgeRect horizontalText:(BOOL)horizontalText
{
    _edgeRectInDocument = edgeRect;
    _horizontalText = horizontalText;
    CGRect frame;
    if (horizontalText) {
        CGFloat length = CGRectGetHeight(edgeRect) + 24.0;
        if (length < 44.0) {
            length = 44.0;
        }
        frame = CGRectMake(CGRectGetMidX(edgeRect) - 22.0, CGRectGetMinY(edgeRect) - 12.0, 44.0, length);
    } else {
        CGFloat length = CGRectGetWidth(edgeRect) + 24.0;
        if (length < 44.0) {
            length = 44.0;
        }
        frame = CGRectMake(CGRectGetMinX(edgeRect) - 12.0, CGRectGetMidY(edgeRect) - 22.0, length, 44.0);
    }
    [self setFrame:frame];
    if ([LIBDiagnostics isCategoryEnabled:4]) {
        LIBDiagnosticLogRateLimitedInternal(4, _representsStart ? @"selection-handle-start" : @"selection-handle-end", 8,
            @"edge=(%.2f,%.2f %.2fx%.2f) frame=(%.2f,%.2f %.2fx%.2f) horizontal=%d",
            edgeRect.origin.x, edgeRect.origin.y, edgeRect.size.width, edgeRect.size.height,
            frame.origin.x, frame.origin.y, frame.size.width, frame.size.height, (int)horizontalText);
    }
    [self setNeedsDisplay];
}

- (CGPoint)anchorPointInView:(id)view
{
    CGPoint point;
    if (!_horizontalText) {
        CGFloat x = _representsStart ? CGRectGetMinX(_edgeRectInDocument) : CGRectGetMaxX(_edgeRectInDocument);
        point = CGPointMake(x, CGRectGetMidY(_edgeRectInDocument));
    } else {
        CGFloat y = _representsStart ? CGRectGetMinY(_edgeRectInDocument) : CGRectGetMaxY(_edgeRectInDocument);
        point = CGPointMake(CGRectGetMidX(_edgeRectInDocument), y);
    }
    UIView *superview = [self superview];
    if (superview == view) {
        return point;
    }
    if (superview == nil) {
        return CGPointZero;
    }
    return [superview convertPoint:point toView:view];
}

- (void)drawRect:(CGRect)rect
{
    CGContextRef context = UIGraphicsGetCurrentContext();
    if (context == NULL) {
        return;
    }
    UIColor *color = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    CGContextSetFillColorWithColor(context, [color CGColor]);
    CGContextSetStrokeColorWithColor(context, [color CGColor]);
    CGContextSetLineWidth(context, 2.0);
    if (!_horizontalText) {
        CGFloat midY = CGRectGetMidY([self bounds]);
        CGFloat start = 12.0;
        CGFloat end = CGRectGetWidth(_edgeRectInDocument) + 12.0;
        CGContextMoveToPoint(context, start, midY);
        CGContextAddLineToPoint(context, end, midY);
        CGContextStrokePath(context);
        CGFloat x = _representsStart ? start : end;
        CGContextFillEllipseInRect(context, CGRectMake(x - 5.0, midY - 5.0, 10.0, 10.0));
    } else {
        CGFloat midX = CGRectGetMidX([self bounds]);
        CGFloat start = 12.0;
        CGFloat end = CGRectGetHeight(_edgeRectInDocument) + 12.0;
        CGContextMoveToPoint(context, midX, start);
        CGContextAddLineToPoint(context, midX, end);
        CGContextStrokePath(context);
        CGFloat y = _representsStart ? start : end;
        CGContextFillEllipseInRect(context, CGRectMake(midX - 5.0, y - 5.0, 10.0, 10.0));
    }
}

- (BOOL)canBecomeFirstResponder
{
    return YES;
}

- (BOOL)canPerformAction:(SEL)action withSender:(id)sender
{
    if ([_owner canPerformMenuAction:action]) {
        return YES;
    }
    return [super canPerformAction:action withSender:sender];
}

- (void)copy:(id)sender
{
    [_owner copySelection:sender];
}

- (void)select:(id)sender
{
    [_owner selectWord:sender];
}

- (void)selectAll:(id)sender
{
    [_owner selectAllText:sender];
}

@end
