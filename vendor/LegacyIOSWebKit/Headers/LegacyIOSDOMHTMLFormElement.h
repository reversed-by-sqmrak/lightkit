// LegacyIOSDOMHTMLFormElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLFORMELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLFORMELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLFormElement : LegacyIOSDOMHTMLElement

@property (copy) NSString * acceptCharset;
@property (copy) NSString * action;
@property (copy) NSString * enctype;
@property (copy) NSString * encoding;
@property (copy) NSString * method;
@property (copy) NSString * name;
@property (copy) NSString * target;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * elements;
@property (readonly, assign) int length;

- (int)structuralComplexityContribution;
- (id)autocomplete;
- (void)setAutocomplete:(id)arg1;
- (BOOL)noValidate;
- (void)setNoValidate:(BOOL)arg1;
- (void)submit;
- (void)reset;
- (BOOL)checkValidity;
@end

#endif
