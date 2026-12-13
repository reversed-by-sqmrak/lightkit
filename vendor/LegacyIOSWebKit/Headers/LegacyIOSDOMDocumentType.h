// LegacyIOSDOMDocumentType, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMDOCUMENTTYPE_H
#define LEGACY_IOS_LEGACYIOSDOMDOCUMENTTYPE_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMNode.h"

@interface LegacyIOSDOMDocumentType : LegacyIOSDOMNode

@property (readonly, copy) NSString * name;
@property (readonly, assign) LegacyIOSDOMNamedNodeMap * entities;
@property (readonly, assign) LegacyIOSDOMNamedNodeMap * notations;
@property (readonly, copy) NSString * publicId;
@property (readonly, copy) NSString * systemId;
@property (readonly, copy) NSString * internalSubset;

- (void)remove;
@end

#endif
