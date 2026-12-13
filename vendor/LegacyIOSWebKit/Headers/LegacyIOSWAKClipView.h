// LegacyIOSWAKClipView, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWAKCLIPVIEW_H
#define LEGACY_IOS_LEGACYIOSWAKCLIPVIEW_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWAKView.h"

@interface LegacyIOSWAKClipView : LegacyIOSWAKView

@property (nonatomic, readonly, assign) LegacyIOSWAKView * documentView;
@property (nonatomic, assign) BOOL copiesOnScroll;

- (id)initWithFrame:(CGRect)arg1;
- (void)dealloc;
- (void)_setDocumentView:(id)arg1;
- (CGRect)documentVisibleRect;
@end

#endif
