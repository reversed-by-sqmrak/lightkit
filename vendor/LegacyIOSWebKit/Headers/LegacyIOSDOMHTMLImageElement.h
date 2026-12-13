// LegacyIOSDOMHTMLImageElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLIMAGEELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLIMAGEELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLImageElement : LegacyIOSDOMHTMLElement

@property (copy) NSString * name;
@property (copy) NSString * align;
@property (copy) NSString * alt;
@property (copy) NSString * border;
@property (assign) int height;
@property (assign) int hspace;
@property (assign) BOOL isMap;
@property (copy) NSString * longDesc;
@property (copy) NSString * src;
@property (copy) NSString * useMap;
@property (assign) int vspace;
@property (assign) int width;
@property (readonly, assign) BOOL complete;
@property (copy) NSString * lowsrc;
@property (readonly, assign) int naturalHeight;
@property (readonly, assign) int naturalWidth;
@property (readonly, assign) int x;
@property (readonly, assign) int y;
@property (readonly, copy) NSString * altDisplayString;
@property (readonly, copy) NSURL * absoluteImageURL;

- (id)dataRepresentation:(BOOL)arg1;
- (id)mimeType;
- (id)crossOrigin;
- (void)setCrossOrigin:(id)arg1;
- (id)srcset;
- (void)setSrcset:(id)arg1;
- (id)sizes;
- (void)setSizes:(id)arg1;
- (id)currentSrc;
@end

#endif
