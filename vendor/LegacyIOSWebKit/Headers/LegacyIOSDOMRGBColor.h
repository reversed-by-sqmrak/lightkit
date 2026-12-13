// LegacyIOSDOMRGBColor, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMRGBCOLOR_H
#define LEGACY_IOS_LEGACYIOSDOMRGBCOLOR_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMRGBColor : LegacyIOSDOMObject

@property (readonly, assign) LegacyIOSDOMCSSPrimitiveValue * red;
@property (readonly, assign) LegacyIOSDOMCSSPrimitiveValue * green;
@property (readonly, assign) LegacyIOSDOMCSSPrimitiveValue * blue;
@property (readonly, assign) LegacyIOSDOMCSSPrimitiveValue * alpha;

- (void)dealloc;
- (CGColorRef)color;
@end

#endif
