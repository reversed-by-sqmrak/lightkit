// LegacyIOSWebNodeHighlighter, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBNODEHIGHLIGHTER_H
#define LEGACY_IOS_LEGACYIOSWEBNODEHIGHLIGHTER_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebNodeHighlighter : NSObject

- (id)initWithInspectedWebView:(id)arg1;
- (void)dealloc;
- (void)highlight;
- (void)hideHighlight;
- (void)didAttachWebNodeHighlight:(id)arg1;
- (void)willDetachWebNodeHighlight:(id)arg1;
@end

#endif
