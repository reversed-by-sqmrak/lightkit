// LegacyIOSDOMHTMLButtonElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLBUTTONELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLBUTTONELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLButtonElement : LegacyIOSDOMHTMLElement

@property (assign) BOOL autofocus;
@property (assign) BOOL disabled;
@property (readonly, assign) LegacyIOSDOMHTMLFormElement * form;
@property (copy) NSString * type;
@property (copy) NSString * name;
@property (copy) NSString * value;
@property (readonly, assign) BOOL willValidate;
@property (copy) NSString * accessKey;

- (int)structuralComplexityContribution;
- (void)click;
@end

#endif
