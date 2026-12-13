// LIBWAKDocumentHostView.
#import "LWKCommon.h"

@interface LIBWAKDocumentHostView : UIView
{
    LIBWebViewHost * _eventTarget;
    NSMutableArray * _legacyOverflowSubviews;
}
@property (nonatomic, assign) LIBWebViewHost * eventTarget;
- (void)addLegacyOverflowSubview:(id)arg1;
- (void)removeLegacyOverflowSubview:(id)arg1;
- (id)legacyOverflowSubviewAtPoint:(CGPoint)arg1;
- (id)hitTest:(CGPoint)arg1 withEvent:(id)arg2;
- (void)touchesBegan:(id)arg1 withEvent:(id)arg2;
- (void)touchesMoved:(id)arg1 withEvent:(id)arg2;
- (void)touchesEnded:(id)arg1 withEvent:(id)arg2;
- (void)touchesCancelled:(id)arg1 withEvent:(id)arg2;
- (void)dealloc;
@end
