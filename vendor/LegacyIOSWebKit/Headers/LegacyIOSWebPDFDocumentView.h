// LegacyIOSWebPDFDocumentView, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_PROTO_LEGACYIOSWEBPDFDOCUMENTVIEW_H
#define LEGACY_IOS_PROTO_LEGACYIOSWEBPDFDOCUMENTVIEW_H

#import "LegacyIOSWebKitTypes.h"

@protocol LegacyIOSWebPDFDocumentView <NSObject>
@optional
- (void)setDataSource:(id)arg1;
- (void)dataSourceUpdated:(id)arg1;
- (void)setNeedsLayout:(BOOL)arg1;
- (void)layout;
- (void)viewWillMoveToHostWindow:(id)arg1;
- (void)viewDidMoveToHostWindow;
@end

#endif
