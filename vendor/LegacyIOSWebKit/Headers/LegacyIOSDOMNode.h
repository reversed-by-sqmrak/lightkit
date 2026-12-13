// LegacyIOSDOMNode, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMNODE_H
#define LEGACY_IOS_LEGACYIOSDOMNODE_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"
#import "LegacyIOSDOMEventTarget.h"

@interface LegacyIOSDOMNode : LegacyIOSDOMObject <LegacyIOSDOMEventTarget, NSCopying>

@property (nonatomic, readonly, assign) LegacyIOSWebArchive * webArchive;
@property (readonly, copy) NSString * nodeName;
@property (copy) NSString * nodeValue;
@property (readonly, assign) unsigned short nodeType;
@property (readonly, assign) LegacyIOSDOMNode * parentNode;
@property (readonly, assign) LegacyIOSDOMNodeList * childNodes;
@property (readonly, assign) LegacyIOSDOMNode * firstChild;
@property (readonly, assign) LegacyIOSDOMNode * lastChild;
@property (readonly, assign) LegacyIOSDOMNode * previousSibling;
@property (readonly, assign) LegacyIOSDOMNode * nextSibling;
@property (readonly, assign) LegacyIOSDOMDocument * ownerDocument;
@property (readonly, copy) NSString * namespaceURI;
@property (copy) NSString * prefix;
@property (readonly, copy) NSString * localName;
@property (readonly, assign) LegacyIOSDOMNamedNodeMap * attributes;
@property (readonly, copy) NSString * baseURI;
@property (copy) NSString * textContent;
@property (readonly, assign) LegacyIOSDOMElement * parentElement;
@property (readonly, assign) BOOL isContentEditable;

- (id)rangeOfContents;
- (id)startPosition;
- (id)endPosition;
- (id)markupString;
- (CGRect)_renderRect:(BOOL *)arg1;
- (id)webArchiveByFilteringSubframes:(id /* block */)arg1;
- (BOOL)isHorizontalWritingMode;
- (void)hidePlaceholder;
- (void)showPlaceholderIfNecessary;
- (id)boundingBoxes;
- (id)absoluteQuads;
- (id)borderRadii;
- (BOOL)containsOnlyInlineObjects;
- (BOOL)isSelectableBlock;
- (id)rangeOfContainingParagraph;
- (float)textHeight;
- (id)findExplodedTextNodeAtPoint:(CGPoint)arg1;
- (id)insertBefore:(id)arg1 :(id)arg2;
- (id)replaceChild:(id)arg1 :(id)arg2;
- (BOOL)isSupported:(id)arg1 :(id)arg2;
- (void)getPreviewSnapshotImage:(CGImageRef *)arg1 andRects:(id *)arg2;
- (id)textRects;
- (CGRect)boundingBox;
- (id)lineBoxRects;
- (_WKQuad)absoluteQuad;
- (_WKQuad)absoluteQuadAndInsideFixedPosition:(BOOL *)arg1;
- (CGRect)boundingBoxUsingTransforms;
- (id)lineBoxQuads;
- (void *)_linkElement;
- (id)hrefURL;
- (id)hrefTarget;
- (CGRect)hrefFrame;
- (id)hrefLabel;
- (id)hrefTitle;
- (CGRect)boundingFrame;
- (_WKQuad)innerFrameQuad;
- (float)computedFontSize;
- (id)nextFocusNode;
- (id)previousFocusNode;
- (id)description;
- (struct RootObject *)_rootObject;
- (void)dealloc;
- (BOOL)isConnected;
- (id)insertBefore:(id)arg1 refChild:(id)arg2;
- (id)replaceChild:(id)arg1 oldChild:(id)arg2;
- (id)removeChild:(id)arg1;
- (id)appendChild:(id)arg1;
- (BOOL)hasChildNodes;
- (id)cloneNode:(BOOL)arg1;
- (void)normalize;
- (BOOL)isSupported:(id)arg1 version:(id)arg2;
- (BOOL)hasAttributes;
- (BOOL)isSameNode:(id)arg1;
- (BOOL)isEqualNode:(id)arg1;
- (id)lookupPrefix:(id)arg1;
- (id)lookupNamespaceURI:(id)arg1;
- (BOOL)isDefaultNamespace:(id)arg1;
- (unsigned short)compareDocumentPosition:(id)arg1;
- (BOOL)contains:(id)arg1;
- (void)inspect;
- (void)addEventListener:(id)arg1 listener:(id)arg2 useCapture:(BOOL)arg3;
- (void)addEventListener:(id)arg1 :(id)arg2 :(BOOL)arg3;
- (void)removeEventListener:(id)arg1 listener:(id)arg2 useCapture:(BOOL)arg3;
- (void)removeEventListener:(id)arg1 :(id)arg2 :(BOOL)arg3;
- (BOOL)dispatchEvent:(id)arg1;

+ (id)_nodeFromJSWrapper:(JSObjectRef)arg1;
@end

#endif
