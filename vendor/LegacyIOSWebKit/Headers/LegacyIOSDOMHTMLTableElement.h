// LegacyIOSDOMHTMLTableElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLTABLEELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLTABLEELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLTableElement : LegacyIOSDOMHTMLElement

@property (retain) LegacyIOSDOMHTMLTableCaptionElement * caption;
@property (retain) LegacyIOSDOMHTMLTableSectionElement * tHead;
@property (retain) LegacyIOSDOMHTMLTableSectionElement * tFoot;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * rows;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * tBodies;
@property (copy) NSString * align;
@property (copy) NSString * bgColor;
@property (copy) NSString * border;
@property (copy) NSString * cellPadding;
@property (copy) NSString * cellSpacing;
@property (copy) NSString * frameBorders;
@property (copy) NSString * rules;
@property (copy) NSString * summary;
@property (copy) NSString * width;

- (int)structuralComplexityContribution;
- (id)createTHead;
- (void)deleteTHead;
- (id)createTFoot;
- (void)deleteTFoot;
- (id)createTBody;
- (id)createCaption;
- (void)deleteCaption;
- (id)insertRow:(int)arg1;
- (void)deleteRow:(int)arg1;
@end

#endif
