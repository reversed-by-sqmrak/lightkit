// LegacyIOSWebFormDelegate, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBFORMDELEGATE_H
#define LEGACY_IOS_LEGACYIOSWEBFORMDELEGATE_H

#import "LegacyIOSWebKitTypes.h"

@protocol LegacyIOSWebFormDelegate <NSObject>
@end

@interface LegacyIOSWebFormDelegate : NSObject <LegacyIOSWebFormDelegate>

- (void)textFieldDidBeginEditing:(id)arg1 inFrame:(id)arg2;
- (void)textFieldDidEndEditing:(id)arg1 inFrame:(id)arg2;
- (void)textDidChangeInTextField:(id)arg1 inFrame:(id)arg2;
- (void)textDidChangeInTextArea:(id)arg1 inFrame:(id)arg2;
- (void)didFocusTextField:(id)arg1 inFrame:(id)arg2;
- (BOOL)textField:(id)arg1 doCommandBySelector:(SEL)arg2 inFrame:(id)arg3;
- (void)frame:(id)arg1 sourceFrame:(id)arg2 willSubmitForm:(id)arg3 withValues:(id)arg4 submissionListener:(id)arg5;
- (void)willSendSubmitEventToForm:(id)arg1 inFrame:(id)arg2 withValues:(id)arg3;

+ (id)_sharedWebFormDelegate;
@end

#endif
