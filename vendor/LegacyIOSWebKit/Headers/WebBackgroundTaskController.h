// WebBackgroundTaskController, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBBACKGROUNDTASKCONTROLLER_H
#define LEGACY_IOS_WEBBACKGROUNDTASKCONTROLLER_H

#import "LegacyIOSWebKitTypes.h"

@interface WebBackgroundTaskController : NSObject

@property (nonatomic, assign) unsigned int invalidBackgroundTaskIdentifier;
@property (nonatomic, copy) id /* block */ backgroundTaskStartBlock;
@property (nonatomic, copy) id /* block */ backgroundTaskEndBlock;

- (void)dealloc;
- (unsigned int)startBackgroundTaskWithExpirationHandler:(id /* block */)arg1;
- (void)endBackgroundTaskWithIdentifier:(unsigned int)arg1;

+ (id)sharedController;
@end

#endif
