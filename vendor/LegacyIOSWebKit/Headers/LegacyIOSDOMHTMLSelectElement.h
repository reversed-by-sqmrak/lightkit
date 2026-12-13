// LegacyIOSDOMHTMLSelectElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLSELECTELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLSELECTELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLSelectElement : LegacyIOSDOMHTMLElement

@property (assign) BOOL autofocus;
@property (assign) BOOL disabled;
@property (readonly, assign) LegacyIOSDOMHTMLFormElement * form;
@property (assign) BOOL multiple;
@property (copy) NSString * name;
@property (assign) int size;
@property (readonly, copy) NSString * type;
@property (readonly, assign) LegacyIOSDOMHTMLOptionsCollection * options;
@property (readonly, assign) int length;
@property (assign) int selectedIndex;
@property (copy) NSString * value;
@property (readonly, assign) BOOL willValidate;

- (unsigned int)completeLength;
- (id)listItemAtIndex:(int)arg1;
- (int)structuralComplexityContribution;
- (void)add:(id)arg1 :(id)arg2;
- (void)_activateItemAtIndex:(int)arg1;
- (void)_activateItemAtIndex:(int)arg1 allowMultipleSelection:(BOOL)arg2;
- (id)item:(unsigned int)arg1;
- (id)namedItem:(id)arg1;
- (void)add:(id)arg1 before:(id)arg2;
- (void)remove:(int)arg1;
@end

#endif
