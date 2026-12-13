// LegacyIOSDOMHTMLAreaElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLAREAELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLAREAELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLAreaElement : LegacyIOSDOMHTMLElement

@property (copy) NSString * alt;
@property (copy) NSString * coords;
@property (assign) BOOL noHref;
@property (copy) NSString * shape;
@property (copy) NSString * target;
@property (copy) NSString * accessKey;
@property (readonly, copy) NSURL * absoluteLinkURL;
@property (copy) NSString * href;
@property (readonly, copy) NSString * protocol;
@property (readonly, copy) NSString * host;
@property (readonly, copy) NSString * hostname;
@property (readonly, copy) NSString * port;
@property (readonly, copy) NSString * pathname;
@property (readonly, copy) NSString * search;
@property (readonly, copy) NSString * hashName;

- (CGRect)boundingBoxWithOwner:(id)arg1;
- (_WKQuad)absoluteQuadWithOwner:(id)arg1;
- (id)boundingBoxesWithOwner:(id)arg1;
- (id)absoluteQuadsWithOwner:(id)arg1;
- (id)ping;
- (void)setPing:(id)arg1;
- (id)rel;
- (void)setRel:(id)arg1;
- (id)relList;
- (id)origin;
@end

#endif
