// LegacyIOSDOMHTMLAnchorElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLANCHORELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLANCHORELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLAnchorElement : LegacyIOSDOMHTMLElement

@property (copy) NSString * charset;
@property (copy) NSString * coords;
@property (copy) NSString * hreflang;
@property (copy) NSString * name;
@property (copy) NSString * rel;
@property (copy) NSString * rev;
@property (copy) NSString * shape;
@property (copy) NSString * target;
@property (copy) NSString * type;
@property (copy) NSString * accessKey;
@property (readonly, copy) NSString * text;
@property (readonly, copy) NSURL * absoluteLinkURL;
@property (copy) NSString * href;
@property (readonly, copy) NSString * protocol;
@property (readonly, copy) NSString * host;
@property (readonly, copy) NSString * hostname;
@property (readonly, copy) NSString * port;
@property (readonly, copy) NSString * pathname;
@property (readonly, copy) NSString * search;
@property (readonly, copy) NSString * hashName;

- (id)download;
- (void)setDownload:(id)arg1;
- (id)ping;
- (void)setPing:(id)arg1;
- (id)relList;
- (id)origin;
@end

#endif
