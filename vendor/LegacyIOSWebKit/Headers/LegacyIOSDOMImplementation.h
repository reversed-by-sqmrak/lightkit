// LegacyIOSDOMImplementation, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMIMPLEMENTATION_H
#define LEGACY_IOS_LEGACYIOSDOMIMPLEMENTATION_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMImplementation : LegacyIOSDOMObject

- (BOOL)hasFeature:(id)arg1 :(id)arg2;
- (id)createDocumentType:(id)arg1 :(id)arg2 :(id)arg3;
- (id)createDocument:(id)arg1 :(id)arg2 :(id)arg3;
- (id)createCSSStyleSheet:(id)arg1 :(id)arg2;
- (void)dealloc;
- (BOOL)hasFeature:(id)arg1 version:(id)arg2;
- (id)createDocumentType:(id)arg1 publicId:(id)arg2 systemId:(id)arg3;
- (id)createDocument:(id)arg1 qualifiedName:(id)arg2 doctype:(id)arg3;
- (id)createCSSStyleSheet:(id)arg1 media:(id)arg2;
- (id)createHTMLDocument:(id)arg1;
@end

#endif
