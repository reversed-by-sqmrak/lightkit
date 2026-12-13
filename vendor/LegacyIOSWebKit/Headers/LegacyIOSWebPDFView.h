// LegacyIOSWebPDFView, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBPDFVIEW_H
#define LEGACY_IOS_LEGACYIOSWEBPDFVIEW_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWAKView.h"
#import "LegacyIOSWebPDFDocumentView.h"
#import "LegacyIOSWebDocumentView.h"
#import "LegacyIOSWebPDFDocumentRepresentation.h"
#import "LegacyIOSWebDocumentRepresentation.h"

@interface LegacyIOSWebPDFView : LegacyIOSWAKView <LegacyIOSWebPDFDocumentView, LegacyIOSWebDocumentView, LegacyIOSWebPDFDocumentRepresentation, LegacyIOSWebDocumentRepresentation>

- (void)dealloc;
- (void)drawPage:(struct CGPDFPage *)arg1;
- (id)_pagesInRect:(CGRect)arg1;
- (void)drawRect:(CGRect)arg1;
- (void)setDataSource:(id)arg1;
- (void)dataSourceUpdated:(id)arg1;
- (void)setNeedsLayout:(BOOL)arg1;
- (void)layout;
- (void)viewWillMoveToHostWindow:(id)arg1;
- (void)viewDidMoveToHostWindow;
- (void)receivedData:(id)arg1 withDataSource:(id)arg2;
- (void)receivedError:(id)arg1 withDataSource:(id)arg2;
- (void)_computePageRects;
- (void)_checkPDFTitle;
- (void)finishedLoadingWithDataSource:(id)arg1;
- (BOOL)canProvideDocumentSource;
- (id)documentSource;
- (id)title;
- (unsigned int)pageNumberForRect:(CGRect)arg1;
- (unsigned int)totalPages;
- (struct CGPDFDocument *)doc;
- (CGRect)rectForPageNumber:(unsigned int)arg1;

+ (id)supportedMIMETypes;
+ (CGColorRef)shadowColor;
+ (CGColorRef)backgroundColor;
+ (Class)_representationClassForWebFrame:(id)arg1;
@end

#endif
