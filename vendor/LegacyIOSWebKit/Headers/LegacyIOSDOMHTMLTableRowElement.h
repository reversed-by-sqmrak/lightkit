// LegacyIOSDOMHTMLTableRowElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLTABLEROWELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLTABLEROWELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLTableRowElement : LegacyIOSDOMHTMLElement

@property (readonly, assign) int rowIndex;
@property (readonly, assign) int sectionRowIndex;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * cells;
@property (copy) NSString * align;
@property (copy) NSString * bgColor;
@property (copy) NSString * ch;
@property (copy) NSString * chOff;
@property (copy) NSString * vAlign;

- (id)insertCell:(int)arg1;
- (void)deleteCell:(int)arg1;
@end

#endif
