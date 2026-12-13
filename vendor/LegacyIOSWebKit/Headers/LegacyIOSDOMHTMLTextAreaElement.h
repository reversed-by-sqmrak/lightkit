// LegacyIOSDOMHTMLTextAreaElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLTEXTAREAELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLTEXTAREAELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLTextAreaElement : LegacyIOSDOMHTMLElement

@property (assign) BOOL autofocus;
@property (assign) BOOL disabled;
@property (readonly, assign) LegacyIOSDOMHTMLFormElement * form;
@property (copy) NSString * name;
@property (assign) BOOL readOnly;
@property (assign) int rows;
@property (assign) int cols;
@property (readonly, copy) NSString * type;
@property (copy) NSString * defaultValue;
@property (copy) NSString * value;
@property (readonly, assign) BOOL willValidate;
@property (assign) int selectionStart;
@property (assign) int selectionEnd;
@property (copy) NSString * accessKey;

- (id)startPosition;
- (id)endPosition;
- (int)structuralComplexityContribution;
- (int)_autocapitalizeType;
- (BOOL)_isEdited;
- (id)dirName;
- (void)setDirName:(id)arg1;
- (int)maxLength;
- (void)setMaxLength:(int)arg1;
- (id)placeholder;
- (void)setPlaceholder:(id)arg1;
- (BOOL)required;
- (void)setRequired:(BOOL)arg1;
- (id)wrap;
- (void)setWrap:(id)arg1;
- (unsigned int)textLength;
- (id)labels;
- (id)selectionDirection;
- (void)setSelectionDirection:(id)arg1;
- (id)autocomplete;
- (void)setAutocomplete:(id)arg1;
- (void)select;
- (void)setRangeText:(id)arg1;
- (void)setRangeText:(id)arg1 start:(unsigned int)arg2 end:(unsigned int)arg3 selectionMode:(id)arg4;
- (void)setSelectionRange:(int)arg1 end:(int)arg2;
- (BOOL)canShowPlaceholder;
- (void)setCanShowPlaceholder:(BOOL)arg1;
@end

#endif
