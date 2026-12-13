// LegacyIOSDOMAttr, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMATTR_H
#define LEGACY_IOS_LEGACYIOSDOMATTR_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMNode.h"

@interface LegacyIOSDOMAttr : LegacyIOSDOMNode

@property (readonly, copy) NSString * name;
@property (readonly, assign) BOOL specified;
@property (copy) NSString * value;
@property (readonly, assign) LegacyIOSDOMElement * ownerElement;
@property (readonly, assign) LegacyIOSDOMCSSStyleDeclaration * style;

- (BOOL)isId;
@end

#endif
