// LIBSelectionHandleView.
#import "LWKCommon.h"

@interface LIBSelectionHandleView : UIView
{
    LIBTextInteractionController * _owner;
    BOOL _representsStart;
    BOOL _horizontalText;
    CGRect _edgeRectInDocument;
}
- (id)initWithOwner:(id)arg1 representsStart:(BOOL)arg2;
- (BOOL)representsStart;
- (void)setEdgeRectInDocument:(CGRect)arg1 horizontalText:(BOOL)arg2;
- (CGPoint)anchorPointInView:(id)arg1;
- (void)drawRect:(CGRect)arg1;
- (BOOL)canBecomeFirstResponder;
- (BOOL)canPerformAction:(SEL)arg1 withSender:(id)arg2;
- (void)copy:(id)arg1;
- (void)select:(id)arg1;
- (void)selectAll:(id)arg1;
@end
