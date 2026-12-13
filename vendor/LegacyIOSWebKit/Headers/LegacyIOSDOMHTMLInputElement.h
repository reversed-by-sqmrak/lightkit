// LegacyIOSDOMHTMLInputElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLINPUTELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLINPUTELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLInputElement : LegacyIOSDOMHTMLElement

@property (copy) NSString * accept;
@property (copy) NSString * alt;
@property (assign) BOOL autofocus;
@property (assign) BOOL defaultChecked;
@property (assign) BOOL checked;
@property (assign) BOOL disabled;
@property (readonly, assign) LegacyIOSDOMHTMLFormElement * form;
@property (retain) LegacyIOSDOMFileList * files;
@property (assign) BOOL indeterminate;
@property (assign) int maxLength;
@property (assign) BOOL multiple;
@property (copy) NSString * name;
@property (assign) BOOL readOnly;
@property (copy) NSString * size;
@property (copy) NSString * src;
@property (copy) NSString * type;
@property (copy) NSString * defaultValue;
@property (copy) NSString * value;
@property (readonly, assign) BOOL willValidate;
@property (assign) int selectionStart;
@property (assign) int selectionEnd;
@property (copy) NSString * align;
@property (copy) NSString * useMap;
@property (copy) NSString * accessKey;
@property (readonly, copy) NSString * altDisplayString;
@property (readonly, copy) NSURL * absoluteImageURL;

- (id)startPosition;
- (id)endPosition;
- (BOOL)_isAutofilled;
- (BOOL)_isAutoFilledAndViewable;
- (void)_setAutofilled:(BOOL)arg1;
- (void)_setAutoFilledAndViewable:(BOOL)arg1;
- (int)structuralComplexityContribution;
- (void)setValueWithChangeEvent:(id)arg1;
- (void)setValueAsNumberWithChangeEvent:(double)arg1;
- (int)_autocapitalizeType;
- (BOOL)_isEdited;
- (BOOL)_isTextField;
- (id)autocomplete;
- (void)setAutocomplete:(id)arg1;
- (id)dirName;
- (void)setDirName:(id)arg1;
- (id)formAction;
- (void)setFormAction:(id)arg1;
- (id)formEnctype;
- (void)setFormEnctype:(id)arg1;
- (id)formMethod;
- (void)setFormMethod:(id)arg1;
- (BOOL)formNoValidate;
- (void)setFormNoValidate:(BOOL)arg1;
- (id)formTarget;
- (void)setFormTarget:(id)arg1;
- (unsigned int)height;
- (void)setHeight:(unsigned int)arg1;
- (id)list;
- (id)max;
- (void)setMax:(id)arg1;
- (id)min;
- (void)setMin:(id)arg1;
- (id)pattern;
- (void)setPattern:(id)arg1;
- (id)placeholder;
- (void)setPlaceholder:(id)arg1;
- (BOOL)required;
- (void)setRequired:(BOOL)arg1;
- (id)step;
- (void)setStep:(id)arg1;
- (double)valueAsDate;
- (void)setValueAsDate:(double)arg1;
- (double)valueAsNumber;
- (void)setValueAsNumber:(double)arg1;
- (unsigned int)width;
- (void)setWidth:(unsigned int)arg1;
- (id)validationMessage;
- (id)labels;
- (id)selectionDirection;
- (void)setSelectionDirection:(id)arg1;
- (BOOL)incremental;
- (void)setIncremental:(BOOL)arg1;
- (void)stepUp:(int)arg1;
- (void)stepDown:(int)arg1;
- (BOOL)checkValidity;
- (void)setCustomValidity:(id)arg1;
- (void)select;
- (void)setRangeText:(id)arg1;
- (void)setRangeText:(id)arg1 start:(unsigned int)arg2 end:(unsigned int)arg3 selectionMode:(id)arg4;
- (void)setSelectionRange:(int)arg1 end:(int)arg2;
- (void)click;
- (void)setValueForUser:(id)arg1;
- (id)_autofillContext;
- (void)insertTextSuggestion:(id)arg1;
- (BOOL)canShowPlaceholder;
- (void)setCanShowPlaceholder:(BOOL)arg1;
@end

#endif
