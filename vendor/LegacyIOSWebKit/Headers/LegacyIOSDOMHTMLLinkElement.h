// LegacyIOSDOMHTMLLinkElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLLINKELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLLINKELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLLinkElement : LegacyIOSDOMHTMLElement

@property (assign) BOOL disabled;
@property (copy) NSString * charset;
@property (copy) NSString * href;
@property (copy) NSString * hreflang;
@property (copy) NSString * media;
@property (copy) NSString * rel;
@property (copy) NSString * rev;
@property (copy) NSString * target;
@property (copy) NSString * type;
@property (readonly, assign) LegacyIOSDOMStyleSheet * sheet;
@property (readonly, copy) NSURL * absoluteLinkURL;

- (BOOL)_mediaQueryMatchesForOrientation:(int)arg1;
- (BOOL)_mediaQueryMatches;
- (id)as;
- (void)setAs:(id)arg1;
- (id)crossOrigin;
- (void)setCrossOrigin:(id)arg1;
- (id)relList;
@end

#endif
