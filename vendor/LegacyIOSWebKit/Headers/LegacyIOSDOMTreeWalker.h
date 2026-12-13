// LegacyIOSDOMTreeWalker, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMTREEWALKER_H
#define LEGACY_IOS_LEGACYIOSDOMTREEWALKER_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMTreeWalker : LegacyIOSDOMObject

@property (readonly, assign) LegacyIOSDOMNode * root;
@property (readonly, assign) unsigned int whatToShow;
@property (readonly, assign) id<LegacyIOSDOMNodeFilter> filter;
@property (readonly, assign) BOOL expandEntityReferences;
@property (retain) LegacyIOSDOMNode * currentNode;

- (void)dealloc;
- (id)parentNode;
- (id)firstChild;
- (id)lastChild;
- (id)previousSibling;
- (id)nextSibling;
- (id)previousNode;
- (id)nextNode;
@end

#endif
