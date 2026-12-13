// LegacyIOSWebPluginContainerCheck, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBPLUGINCONTAINERCHECK_H
#define LEGACY_IOS_LEGACYIOSWEBPLUGINCONTAINERCHECK_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebPluginContainerCheck : NSObject

- (id)initWithRequest:(id)arg1 target:(id)arg2 resultObject:(id)arg3 selector:(SEL)arg4 controller:(id)arg5 contextInfo:(id)arg6;
- (void)dealloc;
- (void)_continueWithPolicy:(unsigned char)arg1;
- (BOOL)_isForbiddenFileLoad;
- (id)_actionInformationWithURL:(id)arg1;
- (void)_askPolicyDelegate;
- (void)start;
- (void)cancel;
- (id)contextInfo;

+ (id)checkWithRequest:(id)arg1 target:(id)arg2 resultObject:(id)arg3 selector:(SEL)arg4 controller:(id)arg5 contextInfo:(id)arg6;
@end

#endif
