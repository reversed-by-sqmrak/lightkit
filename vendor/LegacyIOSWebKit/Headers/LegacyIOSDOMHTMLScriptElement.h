// LegacyIOSDOMHTMLScriptElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLSCRIPTELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLSCRIPTELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLScriptElement : LegacyIOSDOMHTMLElement

@property (copy) NSString * text;
@property (copy) NSString * htmlFor;
@property (copy) NSString * event;
@property (copy) NSString * charset;
@property (assign) BOOL defer;
@property (copy) NSString * src;
@property (copy) NSString * type;

- (BOOL)async;
- (void)setAsync:(BOOL)arg1;
- (id)crossOrigin;
- (void)setCrossOrigin:(id)arg1;
- (id)nonce;
- (void)setNonce:(id)arg1;
@end

#endif
