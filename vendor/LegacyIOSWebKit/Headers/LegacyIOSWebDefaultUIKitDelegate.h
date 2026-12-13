// LegacyIOSWebDefaultUIKitDelegate, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBDEFAULTUIKITDELEGATE_H
#define LEGACY_IOS_LEGACYIOSWEBDEFAULTUIKITDELEGATE_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebDefaultUIKitDelegate : NSObject

- (CGPoint)contentsPointForWebView:(id)arg1;
- (CGRect)documentVisibleRectForWebView:(id)arg1;
- (void)webView:(id)arg1 didStartProvisionalLoadForFrame:(id)arg2;
- (void)webView:(id)arg1 didCommitLoadForFrame:(id)arg2;
- (void)webView:(id)arg1 didFinishLoadForFrame:(id)arg2;
- (void)webView:(id)arg1 saveStateToHistoryItem:(id)arg2 forFrame:(id)arg3;
- (void)webView:(id)arg1 restoreStateFromHistoryItem:(id)arg2 forFrame:(id)arg3 force:(BOOL)arg4;
- (void)webView:(id)arg1 didReceiveViewportArguments:(id)arg2;
- (void)webView:(id)arg1 needsScrollNotifications:(id)arg2 forFrame:(id)arg3;
- (void)webView:(id)arg1 didObserveDeferredContentChange:(int)arg2 forFrame:(id)arg3;
- (void)webViewDidPreventDefaultForEvent:(id)arg1;
- (BOOL)webView:(id)arg1 shouldScrollToPoint:(CGPoint)arg2 forFrame:(id)arg3;
- (void)webView:(id)arg1 willCloseFrame:(id)arg2;
- (void)webView:(id)arg1 didFinishDocumentLoadForFrame:(id)arg2;
- (void)webView:(id)arg1 didFailLoadWithError:(id)arg2 forFrame:(id)arg3;
- (void)webView:(id)arg1 didChangeLocationWithinPageForFrame:(id)arg2;
- (void)webView:(id)arg1 didFirstLayoutInFrame:(id)arg2;
- (void)webView:(id)arg1 didFirstVisuallyNonEmptyLayoutInFrame:(id)arg2;
- (void)webView:(id)arg1 elementDidFocusNode:(id)arg2;
- (void)webView:(id)arg1 elementDidBlurNode:(id)arg2;
- (void)webViewDidRestoreFromPageCache:(id)arg1;
- (void)webViewDidReceiveMobileDocType:(id)arg1;
- (id)webView:(id)arg1 plugInViewWithArguments:(id)arg2 fromPlugInPackage:(id)arg3;
- (void)webView:(id)arg1 willShowFullScreenForPlugInView:(id)arg2;
- (void)webView:(id)arg1 didHideFullScreenForPlugInView:(id)arg2;
- (void)webView:(id)arg1 didReceiveMessage:(id)arg2;
- (BOOL)handleKeyTextCommandForCurrentEvent;
- (BOOL)handleKeyAppCommandForCurrentEvent;
- (void)addInputString:(id)arg1 withFlags:(unsigned int)arg2;
- (void)deleteFromInput;
- (void)deleteFromInputWithFlags:(unsigned int)arg1;
- (void)_webthread_webView:(id)arg1 attachRootLayer:(id)arg2;
- (void)webViewDidCommitCompositingLayerChanges:(id)arg1;
- (void)webView:(id)arg1 didCreateOrUpdateScrollingLayer:(id)arg2 withContentsLayer:(id)arg3 scrollSize:(id)arg4 forNode:(id)arg5 allowHorizontalScrollbar:(BOOL)arg6 allowVerticalScrollbar:(BOOL)arg7;
- (void)webView:(id)arg1 willRemoveScrollingLayer:(id)arg2 withContentsLayer:(id)arg3 forNode:(id)arg4;
- (void)revealedSelectionByScrollingWebFrame:(id)arg1;
- (void)webViewDidLayout:(id)arg1;
- (void)webViewDidStartOverflowScroll:(id)arg1;
- (void)webViewDidEndOverflowScroll:(id)arg1;
- (void)webView:(id)arg1 runOpenPanelForFileButtonWithResultListener:(id)arg2 configuration:(id)arg3;
- (id)checkSpellingOfString:(id)arg1;
- (void)writeDataToPasteboard:(id)arg1;
- (id)readDataFromPasteboard:(id)arg1 withIndex:(int)arg2;
- (int)getPasteboardItemsCount;
- (id)supportedPasteboardTypesForCurrentSelection;
- (CGPoint)interactionLocation;
- (BOOL)shouldRevealCurrentSelectionAfterInsertion;
- (void)showPlaybackTargetPicker:(BOOL)arg1 fromRect:(CGRect)arg2;
- (int)deviceOrientation;
- (BOOL)shouldSuppressPasswordEcho;
- (BOOL)hasRichlyEditableSelection;
- (BOOL)performsTwoStepPaste:(id)arg1;
- (BOOL)performTwoStepDrop:(id)arg1 atDestination:(id)arg2 isMove:(BOOL)arg3;
- (int)getPasteboardChangeCount;
- (void)webView:(id)arg1 willAddPlugInView:(id)arg2;
- (void)webViewDidDrawTiles:(id)arg1;
- (void)webView:(id)arg1 addMessageToConsole:(id)arg2 withSource:(id)arg3;

+ (id)sharedUIKitDelegate;
@end

#endif
