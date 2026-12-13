// LIBTextInteractionController.
#import "LWKCommon.h"

@interface LIBTextInteractionController : NSObject <UIGestureRecognizerDelegate, UIActionSheetDelegate>
{
    id _webView;
    UIView * _documentHostView;
    UIView * _menuResponder;
    CALayer * _caretLayer;
    NSMutableArray * _selectionLayers;
    LIBSelectionHandleView * _startHandleView;
    LIBSelectionHandleView * _endHandleView;
    UILongPressGestureRecognizer * _longPressRecognizer;
    UIScrollView * _containingScrollView;
    CGRect _visibleDocumentRect;
    CGRect _selectionBoundingRect;
    CGPoint _dragTouchOffset;
    NSInteger _selectionState;
    BOOL _editableElementFocused;
    BOOL _refreshScheduled;
    BOOL _refreshAgain;
    NSUInteger _refreshGeneration;
    BOOL _showMenuAfterRefresh;
    BOOL _draggingSelection;
    BOOL _dragBaseIsStart;
    BOOL _scrollViewWasEnabled;
    BOOL _invalidated;
    UIActionSheet * _elementActionSheet;
    NSURL * _elementLinkURL;
    NSURL * _elementImageURL;
    NSInteger _elementOpenButtonIndex;
    NSInteger _elementOpenNewTabButtonIndex;
    NSInteger _elementCopyButtonIndex;
    NSInteger _elementSaveImageButtonIndex;
    NSURLConnection * _elementImageFetchConnection;
    NSMutableData * _elementImageFetchData;
    BOOL _elementImageFetchIsForSaving;
}
- (id)initWithWebView:(id)arg1 documentHostView:(id)arg2 menuResponder:(id)arg3;
- (void)engineContentDidChange:(id)arg1;
- (void)engineContentNameDidChangeOnMainThread:(id)arg1;
- (BOOL)hasActiveTextInteraction;
- (void)scheduleCaretRefresh;
- (void)refreshCaret;
- (void)applyCaretRefreshResultOnMainThread:(id)arg1;
- (void)resetCaretBlink;
- (void)hideCaret;
- (void)hideSelectionChrome;
- (void)didCompleteTapAtDocumentPoint:(CGPoint)arg1;
- (void)handleLongPress:(id)arg1;
- (BOOL)gestureRecognizer:(id)arg1 shouldReceiveTouch:(id)arg2;
- (void)presentElementActionMenuWithInfo:(id)arg1;
- (void)dismissElementActionSheet;
- (void)actionSheet:(id)arg1 clickedButtonAtIndex:(NSInteger)arg2;
- (void)actionSheet:(id)arg1 didDismissWithButtonIndex:(NSInteger)arg2;
- (void)beginImageFetch:(id)arg1 forSaving:(BOOL)arg2;
- (void)cancelImageFetch;
- (void)connection:(id)arg1 didReceiveData:(id)arg2;
- (void)connection:(id)arg1 didFailWithError:(id)arg2;
- (void)connectionDidFinishLoading:(id)arg1;
- (void)finishImageFetchWithImage:(id)arg1;
- (void)finishSelectionDragShowingMenu:(BOOL)arg1;
- (void)handleSelectionPan:(id)arg1;
- (BOOL)canPerformMenuAction:(SEL)arg1;
- (void)copySelection:(id)arg1;
- (void)copySelectedStringToPasteboardOnMainThread:(id)arg1;
- (void)selectWord:(id)arg1;
- (void)selectAllText:(id)arg1;
- (void)showSelectionMenuAfterRefresh;
- (void)positionSelectionMenuAnimated:(BOOL)arg1;
- (void)hideSelectionMenu;
- (void)editableElementFocusDidChange:(BOOL)arg1;
- (void)navigationDidStart;
- (void)documentGeometryDidChange;
- (void)documentDidScrollToVisibleRect:(CGRect)arg1;
- (void)ensureCaretLayerIsFrontmost;
- (void)invalidate;
- (void)dealloc;
@end
