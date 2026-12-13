// LegacyIOSDOMHTMLTableSectionElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLTABLESECTIONELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLTABLESECTIONELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLTableSectionElement : LegacyIOSDOMHTMLElement

@property (copy) NSString * align;
@property (copy) NSString * ch;
@property (copy) NSString * chOff;
@property (copy) NSString * vAlign;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * rows;

- (id)insertRow:(int)arg1;
- (void)deleteRow:(int)arg1;
@end

#endif
