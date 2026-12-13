// LegacyIOSWebPDFDocumentRepresentation, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_PROTO_LEGACYIOSWEBPDFDOCUMENTREPRESENTATION_H
#define LEGACY_IOS_PROTO_LEGACYIOSWEBPDFDOCUMENTREPRESENTATION_H

#import "LegacyIOSWebKitTypes.h"

@protocol LegacyIOSWebPDFDocumentRepresentation <NSObject>
@optional
- (void)setDataSource:(id)arg1;
- (void)receivedData:(id)arg1 withDataSource:(id)arg2;
- (void)receivedError:(id)arg1 withDataSource:(id)arg2;
- (void)finishedLoadingWithDataSource:(id)arg1;
- (BOOL)canProvideDocumentSource;
- (id)documentSource;
- (id)title;
@end

#endif
