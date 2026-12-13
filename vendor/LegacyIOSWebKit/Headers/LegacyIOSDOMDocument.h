// LegacyIOSDOMDocument, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMDOCUMENT_H
#define LEGACY_IOS_LEGACYIOSDOMDOCUMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMNode.h"

@interface LegacyIOSDOMDocument : LegacyIOSDOMNode

@property (nonatomic, readonly, assign) LegacyIOSWebFrame * webFrame;
@property (readonly, assign) LegacyIOSDOMDocumentType * doctype;
@property (readonly, assign) LegacyIOSDOMImplementation * implementation;
@property (readonly, assign) LegacyIOSDOMElement * documentElement;
@property (readonly, copy) NSString * inputEncoding;
@property (readonly, copy) NSString * xmlEncoding;
@property (copy) NSString * xmlVersion;
@property (assign) BOOL xmlStandalone;
@property (copy) NSString * documentURI;
@property (readonly, assign) LegacyIOSDOMAbstractView * defaultView;
@property (readonly, assign) LegacyIOSDOMStyleSheetList * styleSheets;
@property (copy) NSString * title;
@property (readonly, copy) NSString * referrer;
@property (readonly, copy) NSString * domain;
@property (readonly, copy) NSString * URL;
@property (copy) NSString * cookie;
@property (retain) LegacyIOSDOMHTMLElement * body;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * images;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * applets;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * links;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * forms;
@property (readonly, assign) LegacyIOSDOMHTMLCollection * anchors;
@property (readonly, copy) NSString * lastModified;
@property (copy) NSString * charset;
@property (readonly, copy) NSString * defaultCharset;
@property (readonly, copy) NSString * readyState;
@property (readonly, copy) NSString * characterSet;
@property (readonly, copy) NSString * preferredStylesheetSet;
@property (copy) NSString * selectedStylesheetSet;
@property (readonly, assign) LegacyIOSDOMElement * activeElement;

- (id)_documentRange;
- (id)URLWithAttributeString:(id)arg1;
- (id)createProcessingInstruction:(id)arg1 :(id)arg2;
- (id)importNode:(id)arg1 :(BOOL)arg2;
- (id)createElementNS:(id)arg1 :(id)arg2;
- (id)createAttributeNS:(id)arg1 :(id)arg2;
- (id)getElementsByTagNameNS:(id)arg1 :(id)arg2;
- (id)createNodeIterator:(id)arg1 :(unsigned int)arg2 :(id)arg3 :(BOOL)arg4;
- (id)createTreeWalker:(id)arg1 :(unsigned int)arg2 :(id)arg3 :(BOOL)arg4;
- (id)getOverrideStyle:(id)arg1 :(id)arg2;
- (id)createExpression:(id)arg1 :(id)arg2;
- (id)evaluate:(id)arg1 :(id)arg2 :(id)arg3 :(unsigned short)arg4 :(id)arg5;
- (id)getComputedStyle:(id)arg1 :(id)arg2;
- (id)contentType;
- (id)dir;
- (void)setDir:(id)arg1;
- (id)head;
- (id)compatMode;
- (BOOL)webkitIsFullScreen;
- (BOOL)webkitFullScreenKeyboardInputAllowed;
- (id)webkitCurrentFullScreenElement;
- (BOOL)webkitFullscreenEnabled;
- (id)webkitFullscreenElement;
- (id)visibilityState;
- (BOOL)hidden;
- (id)currentScript;
- (id)origin;
- (id)scrollingElement;
- (id)children;
- (id)firstElementChild;
- (id)lastElementChild;
- (unsigned int)childElementCount;
- (id)createElement:(id)arg1;
- (id)createDocumentFragment;
- (id)createTextNode:(id)arg1;
- (id)createComment:(id)arg1;
- (id)createCDATASection:(id)arg1;
- (id)createProcessingInstruction:(id)arg1 data:(id)arg2;
- (id)createAttribute:(id)arg1;
- (id)createEntityReference:(id)arg1;
- (id)getElementsByTagName:(id)arg1;
- (id)importNode:(id)arg1 deep:(BOOL)arg2;
- (id)createElementNS:(id)arg1 qualifiedName:(id)arg2;
- (id)createAttributeNS:(id)arg1 qualifiedName:(id)arg2;
- (id)getElementsByTagNameNS:(id)arg1 localName:(id)arg2;
- (id)adoptNode:(id)arg1;
- (id)createEvent:(id)arg1;
- (id)createRange;
- (id)createNodeIterator:(id)arg1 whatToShow:(unsigned int)arg2 filter:(id)arg3 expandEntityReferences:(BOOL)arg4;
- (id)createTreeWalker:(id)arg1 whatToShow:(unsigned int)arg2 filter:(id)arg3 expandEntityReferences:(BOOL)arg4;
- (id)getOverrideStyle:(id)arg1 pseudoElement:(id)arg2;
- (id)createExpression:(id)arg1 resolver:(id)arg2;
- (id)createNSResolver:(id)arg1;
- (id)evaluate:(id)arg1 contextNode:(id)arg2 resolver:(id)arg3 type:(unsigned short)arg4 inResult:(id)arg5;
- (BOOL)execCommand:(id)arg1 userInterface:(BOOL)arg2 value:(id)arg3;
- (BOOL)execCommand:(id)arg1 userInterface:(BOOL)arg2;
- (BOOL)execCommand:(id)arg1;
- (BOOL)queryCommandEnabled:(id)arg1;
- (BOOL)queryCommandIndeterm:(id)arg1;
- (BOOL)queryCommandState:(id)arg1;
- (BOOL)queryCommandSupported:(id)arg1;
- (id)queryCommandValue:(id)arg1;
- (id)getElementsByName:(id)arg1;
- (id)elementFromPoint:(int)arg1 y:(int)arg2;
- (id)caretRangeFromPoint:(int)arg1 y:(int)arg2;
- (id)createCSSStyleDeclaration;
- (id)getComputedStyle:(id)arg1 pseudoElement:(id)arg2;
- (id)getMatchedCSSRules:(id)arg1 pseudoElement:(id)arg2;
- (id)getMatchedCSSRules:(id)arg1 pseudoElement:(id)arg2 authorOnly:(BOOL)arg3;
- (id)getElementsByClassName:(id)arg1;
- (BOOL)hasFocus;
- (void)webkitCancelFullScreen;
- (void)webkitExitFullscreen;
- (id)getElementById:(id)arg1;
- (id)querySelector:(id)arg1;
- (id)querySelectorAll:(id)arg1;
@end

#endif
