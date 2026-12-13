// LegacyIOSWebNodeHighlightView, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBNODEHIGHLIGHTVIEW_H
#define LEGACY_IOS_LEGACYIOSWEBNODEHIGHLIGHTVIEW_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWAKView.h"

@interface LegacyIOSWebNodeHighlightView : LegacyIOSWAKView

- (void)_removeAllLayers;
- (id)initWithWebNodeHighlight:(id)arg1;
- (void)dealloc;
- (void)detachFromWebNodeHighlight;
- (BOOL)isFlipped;
- (void)_attach:(id)arg1 numLayers:(unsigned int)arg2;
- (void)_layoutForNodeHighlight:(void *)arg1 parent:(id)arg2;
- (void)_layoutForRectsHighlight:(void *)arg1 parent:(id)arg2;
- (void)layoutSublayers:(id)arg1;
- (id)webNodeHighlight;
@end

#endif
