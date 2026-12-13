// LegacyIOSDOMElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMNode.h"

@interface LegacyIOSDOMElement : LegacyIOSDOMNode

@property (readonly, copy) NSString * tagName;
@property (readonly, assign) LegacyIOSDOMCSSStyleDeclaration * style;
@property (readonly, assign) int offsetLeft;
@property (readonly, assign) int offsetTop;
@property (readonly, assign) int offsetWidth;
@property (readonly, assign) int offsetHeight;
@property (readonly, assign) int clientLeft;
@property (readonly, assign) int clientTop;
@property (readonly, assign) int clientWidth;
@property (readonly, assign) int clientHeight;
@property (assign) int scrollLeft;
@property (assign) int scrollTop;
@property (readonly, assign) int scrollWidth;
@property (readonly, assign) int scrollHeight;
@property (readonly, assign) LegacyIOSDOMElement * offsetParent;
@property (copy) NSString * innerHTML;
@property (copy) NSString * outerHTML;
@property (copy) NSString * className;
@property (readonly, copy) NSString * innerText;
@property (readonly, assign) LegacyIOSDOMElement * previousElementSibling;
@property (readonly, assign) LegacyIOSDOMElement * nextElementSibling;
@property (readonly, assign) LegacyIOSDOMElement * firstElementChild;
@property (readonly, assign) LegacyIOSDOMElement * lastElementChild;
@property (readonly, assign) unsigned int childElementCount;
@property (readonly, assign) CGRect boundsInRootViewSpace;

- (int)structuralComplexityContribution;
- (void)setAttribute:(id)arg1 :(id)arg2;
- (id)getAttributeNS:(id)arg1 :(id)arg2;
- (void)setAttributeNS:(id)arg1 :(id)arg2 :(id)arg3;
- (void)removeAttributeNS:(id)arg1 :(id)arg2;
- (id)getElementsByTagNameNS:(id)arg1 :(id)arg2;
- (id)getAttributeNodeNS:(id)arg1 :(id)arg2;
- (BOOL)hasAttributeNS:(id)arg1 :(id)arg2;
- (void)scrollByLines:(int)arg1;
- (void)scrollByPages:(int)arg1;
- (CTFontRef)_font;
- (id)_getURLAttribute:(id)arg1;
- (BOOL)isFocused;
- (id)classList;
- (id)uiactions;
- (void)setUiactions:(id)arg1;
- (id)children;
- (id)getAttribute:(id)arg1;
- (void)setAttribute:(id)arg1 value:(id)arg2;
- (void)removeAttribute:(id)arg1;
- (id)getAttributeNode:(id)arg1;
- (id)setAttributeNode:(id)arg1;
- (id)removeAttributeNode:(id)arg1;
- (id)getElementsByTagName:(id)arg1;
- (id)getAttributeNS:(id)arg1 localName:(id)arg2;
- (void)setAttributeNS:(id)arg1 qualifiedName:(id)arg2 value:(id)arg3;
- (void)removeAttributeNS:(id)arg1 localName:(id)arg2;
- (id)getElementsByTagNameNS:(id)arg1 localName:(id)arg2;
- (id)getAttributeNodeNS:(id)arg1 localName:(id)arg2;
- (id)setAttributeNodeNS:(id)arg1;
- (BOOL)hasAttribute:(id)arg1;
- (BOOL)hasAttributeNS:(id)arg1 localName:(id)arg2;
- (void)focus;
- (void)blur;
- (void)scrollIntoView:(BOOL)arg1;
- (void)scrollIntoViewIfNeeded:(BOOL)arg1;
- (id)getElementsByClassName:(id)arg1;
- (BOOL)matches:(id)arg1;
- (id)closest:(id)arg1;
- (BOOL)webkitMatchesSelector:(id)arg1;
- (void)webkitRequestFullScreen:(unsigned short)arg1;
- (void)webkitRequestFullscreen;
- (void)remove;
- (id)querySelector:(id)arg1;
- (id)querySelectorAll:(id)arg1;

+ (id)_DOMElementFromJSContext:(JSContextRef)arg1 value:(JSObjectRef)arg2;
@end

#endif
