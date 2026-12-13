// LegacyIOSWebOpenPanelResultListener, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBOPENPANELRESULTLISTENER_H
#define LEGACY_IOS_LEGACYIOSWEBOPENPANELRESULTLISTENER_H

#import "LegacyIOSWebKitTypes.h"

@protocol LegacyIOSWebOpenPanelResultListener <NSObject>
@end

@interface LegacyIOSWebOpenPanelResultListener : NSObject <LegacyIOSWebOpenPanelResultListener>

- (id)initWithChooser:(void *)arg1;
- (void)cancel;
- (void)chooseFilename:(id)arg1;
- (void)chooseFilenames:(id)arg1;
- (void)chooseFilename:(id)arg1 displayString:(id)arg2 iconImage:(CGImageRef)arg3;
- (void)chooseFilenames:(id)arg1 displayString:(id)arg2 iconImage:(CGImageRef)arg3;
@end

#endif
