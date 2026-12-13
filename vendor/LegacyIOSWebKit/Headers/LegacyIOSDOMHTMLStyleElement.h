// LegacyIOSDOMHTMLStyleElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLSTYLEELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLSTYLEELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLStyleElement : LegacyIOSDOMHTMLElement

@property (assign) BOOL disabled;
@property (copy) NSString * media;
@property (copy) NSString * type;
@property (readonly, assign) LegacyIOSDOMStyleSheet * sheet;

- (id)nonce;
- (void)setNonce:(id)arg1;
@end

#endif
