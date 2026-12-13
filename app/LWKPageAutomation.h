// LWKPageAutomation protocol.
#import "LWKCommon.h"

@protocol LWKPageAutomation <NSObject>
- (BOOL)automationTapAtViewportPoint:(CGPoint)arg1;
- (id)automationViewportElementMatchingSelector:(id)arg1 atIndex:(NSUInteger)arg2;
- (BOOL)automationScrollToDocumentPoint:(CGPoint)arg1 animated:(BOOL)arg2;
- (BOOL)automationInsertText:(id)arg1;
- (id)automationState;
@end
