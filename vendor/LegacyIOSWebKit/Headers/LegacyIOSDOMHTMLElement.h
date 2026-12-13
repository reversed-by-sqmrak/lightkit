// LegacyIOSDOMHTMLElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMElement.h"

@interface LegacyIOSDOMHTMLElement : LegacyIOSDOMElement

@property (copy) NSString * title;
@property (copy) NSString * lang;
@property (copy) NSString * dir;
@property (assign) int tabIndex;
@property (copy) NSString * accessKey;
@property (copy) NSString * innerText;
@property (copy) NSString * outerText;
@property (copy) NSString * contentEditable;
@property (readonly, assign) BOOL isContentEditable;
@property (copy) NSString * idName;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * children;
@property (readonly, copy) NSString * titleDisplayString;

- (int)structuralComplexityContribution;
- (int)scrollXOffset;
- (int)scrollYOffset;
- (void)setScrollXOffset:(int)arg1 scrollYOffset:(int)arg2;
- (void)setScrollXOffset:(int)arg1 scrollYOffset:(int)arg2 adjustForIOSCaret:(BOOL)arg3;
- (void)absolutePosition:(int *)arg1 :(int *)arg2 :(int *)arg3 :(int *)arg4;
- (BOOL)translate;
- (void)setTranslate:(BOOL)arg1;
- (BOOL)draggable;
- (void)setDraggable:(BOOL)arg1;
- (id)webkitdropzone;
- (void)setWebkitdropzone:(id)arg1;
- (BOOL)hidden;
- (void)setHidden:(BOOL)arg1;
- (BOOL)spellcheck;
- (void)setSpellcheck:(BOOL)arg1;
- (id)insertAdjacentElement:(id)arg1 element:(id)arg2;
- (void)insertAdjacentHTML:(id)arg1 html:(id)arg2;
- (void)insertAdjacentText:(id)arg1 text:(id)arg2;
- (void)click;
- (BOOL)autocorrect;
- (void)setAutocorrect:(BOOL)arg1;
- (id)autocapitalize;
- (void)setAutocapitalize:(id)arg1;
@end

#endif
