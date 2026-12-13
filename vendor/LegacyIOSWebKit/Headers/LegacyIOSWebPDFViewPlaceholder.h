// LegacyIOSWebPDFViewPlaceholder, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBPDFVIEWPLACEHOLDER_H
#define LEGACY_IOS_LEGACYIOSWEBPDFVIEWPLACEHOLDER_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWAKView.h"
#import "LegacyIOSWebPDFDocumentView.h"
#import "LegacyIOSWebDocumentView.h"
#import "LegacyIOSWebPDFDocumentRepresentation.h"
#import "LegacyIOSWebDocumentRepresentation.h"

@interface LegacyIOSWebPDFViewPlaceholder : LegacyIOSWAKView <LegacyIOSWebPDFDocumentView, LegacyIOSWebDocumentView, LegacyIOSWebPDFDocumentRepresentation, LegacyIOSWebDocumentRepresentation>

@property (retain) NSArray * pageRects;
@property (retain) NSArray * pageYOrigins;
@property (retain) NSString * title;
@property (assign) NSObject<WebPDFViewPlaceholderDelegate> * delegate;
@property (readonly, assign) struct CGPDFDocument * document;
@property (readonly, assign) struct CGPDFDocument * doc;
@property (readonly, assign) unsigned int totalPages;
@property (assign) CGSize containerSize;
@property (nonatomic, readonly, assign) BOOL didCompleteLayout;

- (void)setDocument:(struct CGPDFDocument *)arg1;
- (void)clearDocument;
- (void)dealloc;
- (void)setDataSource:(id)arg1;
- (void)_notifyDidCompleteLayout;
- (void)dataSourceUpdated:(id)arg1;
- (void)layout;
- (void)viewWillMoveToHostWindow:(id)arg1;
- (void)viewDidMoveToHostWindow;
- (void)receivedData:(id)arg1 withDataSource:(id)arg2;
- (void)receivedError:(id)arg1 withDataSource:(id)arg2;
- (void)_doPostLoadOrUnlockTasks;
- (void)finishedLoadingWithDataSource:(id)arg1;
- (BOOL)canProvideDocumentSource;
- (id)documentSource;
- (void)_evaluateJSForDocument:(struct CGPDFDocument *)arg1;
- (void)_updateTitleForURL:(id)arg1;
- (void)_updateTitleForDocumentIfAvailable;
- (CGRect)_getPDFPageBounds:(struct CGPDFPage *)arg1;
- (CGSize)_computePageRects:(struct CGPDFDocument *)arg1;
- (void)didUnlockDocument;
- (CGRect)rectForPageNumber:(unsigned int)arg1;
- (void)simulateClickOnLinkToURL:(id)arg1;

+ (void)setAsPDFDocRepAndView;
+ (Class)_representationClassForWebFrame:(id)arg1;
+ (id)supportedMIMETypes;
@end

#endif
