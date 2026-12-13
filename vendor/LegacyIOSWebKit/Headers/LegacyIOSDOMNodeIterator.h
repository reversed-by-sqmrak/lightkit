// LegacyIOSDOMNodeIterator, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMNODEITERATOR_H
#define LEGACY_IOS_LEGACYIOSDOMNODEITERATOR_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMNodeIterator : LegacyIOSDOMObject

@property (readonly, assign) LegacyIOSDOMNode * root;
@property (readonly, assign) unsigned int whatToShow;
@property (readonly, assign) id<LegacyIOSDOMNodeFilter> filter;
@property (readonly, assign) BOOL expandEntityReferences;
@property (readonly, assign) LegacyIOSDOMNode * referenceNode;
@property (readonly, assign) BOOL pointerBeforeReferenceNode;

- (void)dealloc;
- (id)nextNode;
- (id)previousNode;
- (void)detach;
@end

#endif
