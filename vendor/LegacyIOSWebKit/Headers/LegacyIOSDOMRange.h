// LegacyIOSDOMRange, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMRANGE_H
#define LEGACY_IOS_LEGACYIOSDOMRANGE_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMRange : LegacyIOSDOMObject

@property (nonatomic, readonly, assign) LegacyIOSWebArchive * webArchive;
@property (nonatomic, readonly, copy) NSString * markupString;
@property (readonly, assign) LegacyIOSDOMNode * startContainer;
@property (readonly, assign) int startOffset;
@property (readonly, assign) LegacyIOSDOMNode * endContainer;
@property (readonly, assign) int endOffset;
@property (readonly, assign) BOOL collapsed;
@property (readonly, assign) LegacyIOSDOMNode * commonAncestorContainer;
@property (readonly, copy) NSString * text;

- (id)startPosition;
- (id)endPosition;
- (id)enclosingWordRange;
- (void)move:(unsigned long)arg1 inDirection:(int)arg2;
- (void)extend:(unsigned long)arg1 inDirection:(int)arg2;
- (id)firstNode;
- (void)setStart:(id)arg1 :(int)arg2;
- (void)setEnd:(id)arg1 :(int)arg2;
- (short)compareBoundaryPoints:(unsigned short)arg1 :(id)arg2;
- (id)description;
- (id)_text;
- (CGRect)boundingBox;
- (CGImageRef)renderedImageForcingBlackText:(BOOL)arg1;
- (id)textRects;
- (id)lineBoxRects;
- (void)dealloc;
- (void)setStart:(id)arg1 offset:(int)arg2;
- (void)setEnd:(id)arg1 offset:(int)arg2;
- (void)setStartBefore:(id)arg1;
- (void)setStartAfter:(id)arg1;
- (void)setEndBefore:(id)arg1;
- (void)setEndAfter:(id)arg1;
- (void)collapse:(BOOL)arg1;
- (void)selectNode:(id)arg1;
- (void)selectNodeContents:(id)arg1;
- (short)compareBoundaryPoints:(unsigned short)arg1 sourceRange:(id)arg2;
- (void)deleteContents;
- (id)extractContents;
- (id)cloneContents;
- (void)insertNode:(id)arg1;
- (void)surroundContents:(id)arg1;
- (id)cloneRange;
- (id)toString;
- (void)detach;
- (id)createContextualFragment:(id)arg1;
- (short)compareNode:(id)arg1;
- (BOOL)intersectsNode:(id)arg1;
- (short)comparePoint:(id)arg1 offset:(int)arg2;
- (BOOL)isPointInRange:(id)arg1 offset:(int)arg2;
- (void)expand:(id)arg1;

+ (id)rangeForFirstPosition:(id)arg1 second:(id)arg2;
@end

#endif
