// LegacyIOSDOMHTMLDocument, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLDOCUMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLDOCUMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMDocument.h"

@interface LegacyIOSDOMHTMLDocument : LegacyIOSDOMDocument

@property (readonly, assign) LegacyIOSDOMHTMLCollection * embeds;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * plugins;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * scripts;
@property (readonly, assign) int width;
@property (readonly, assign) int height;
@property (copy) NSString * dir;
@property (copy) NSString * designMode;
@property (readonly, copy) NSString * compatMode;
@property (copy) NSString * bgColor;
@property (copy) NSString * fgColor;
@property (copy) NSString * alinkColor;
@property (copy) NSString * linkColor;
@property (copy) NSString * vlinkColor;

- (id)_createDocumentFragmentWithMarkupString:(id)arg1 baseURLString:(id)arg2;
- (id)_createDocumentFragmentWithText:(id)arg1;
- (id)createDocumentFragmentWithMarkupString:(id)arg1 baseURL:(id)arg2;
- (id)createDocumentFragmentWithText:(id)arg1;
- (void)open;
- (void)close;
- (void)write:(id)arg1;
- (void)writeln:(id)arg1;
- (void)clear;
- (void)captureEvents;
- (void)releaseEvents;
@end

#endif
