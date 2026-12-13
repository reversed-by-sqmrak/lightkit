// LegacyIOSDOMCSSPrimitiveValue, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMCSSPRIMITIVEVALUE_H
#define LEGACY_IOS_LEGACYIOSDOMCSSPRIMITIVEVALUE_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMCSSValue.h"

@interface LegacyIOSDOMCSSPrimitiveValue : LegacyIOSDOMCSSValue

@property (readonly, assign) unsigned short primitiveType;

- (void)setFloatValue:(unsigned short)arg1 :(float)arg2;
- (void)setStringValue:(unsigned short)arg1 :(id)arg2;
- (void)setFloatValue:(unsigned short)arg1 floatValue:(float)arg2;
- (float)getFloatValue:(unsigned short)arg1;
- (void)setStringValue:(unsigned short)arg1 stringValue:(id)arg2;
- (id)getStringValue;
- (id)getCounterValue;
- (id)getRectValue;
- (id)getRGBColorValue;
@end

#endif
