// LegacyIOSWebPlainWhiteView, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBPLAINWHITEVIEW_H
#define LEGACY_IOS_LEGACYIOSWEBPLAINWHITEVIEW_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWAKView.h"
#import "LegacyIOSWebDocumentView.h"
#import "LegacyIOSWebDocumentElement.h"

@interface LegacyIOSWebPlainWhiteView : LegacyIOSWAKView <LegacyIOSWebDocumentView, LegacyIOSWebDocumentElement>

- (void)drawRect:(CGRect)arg1;
- (void)setDataSource:(id)arg1;
- (void)dataSourceUpdated:(id)arg1;
- (void)setNeedsLayout:(BOOL)arg1;
- (void)layout;
- (void)viewWillMoveToHostWindow:(id)arg1;
- (void)viewDidMoveToHostWindow;
- (id)elementAtPoint:(CGPoint)arg1;
- (id)elementAtPoint:(CGPoint)arg1 allowShadowContent:(BOOL)arg2;
@end

#endif
