// LegacyIOSDOMStyleSheet, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMSTYLESHEET_H
#define LEGACY_IOS_LEGACYIOSDOMSTYLESHEET_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMStyleSheet : LegacyIOSDOMObject

@property (readonly, copy) NSString * type;
@property (assign) BOOL disabled;
@property (readonly, assign) LegacyIOSDOMNode * ownerNode;
@property (readonly, assign) LegacyIOSDOMStyleSheet * parentStyleSheet;
@property (readonly, copy) NSString * href;
@property (readonly, copy) NSString * title;
@property (readonly, assign) LegacyIOSDOMMediaList * media;

- (void)dealloc;
@end

#endif
