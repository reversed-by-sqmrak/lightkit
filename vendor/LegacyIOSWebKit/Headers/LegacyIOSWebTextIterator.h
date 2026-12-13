// LegacyIOSWebTextIterator, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBTEXTITERATOR_H
#define LEGACY_IOS_LEGACYIOSWEBTEXTITERATOR_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebTextIterator : NSObject

- (id)currentNode;
- (id)currentText;
- (void)dealloc;
- (id)initWithRange:(id)arg1;
- (void)advance;
- (BOOL)atEnd;
- (id)currentRange;
- (unsigned short *)currentTextPointer;
- (unsigned int)currentTextLength;
@end

#endif
