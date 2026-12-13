// LegacyIOSWebDocumentSelection, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_PROTO_LEGACYIOSWEBDOCUMENTSELECTION_H
#define LEGACY_IOS_PROTO_LEGACYIOSWEBDOCUMENTSELECTION_H

#import "LegacyIOSWebKitTypes.h"

@protocol LegacyIOSWebDocumentSelection <NSObject>
@optional
- (BOOL)supportsTextEncoding;
- (id)string;
- (id)selectedString;
- (void)selectAll;
- (void)deselectAll;
@end

#endif
