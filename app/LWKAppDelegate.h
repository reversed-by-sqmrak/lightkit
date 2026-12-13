// LWKAppDelegate.
#import "LWKCommon.h"

@interface LWKAppDelegate : NSObject <UIApplicationDelegate>
{
    UIWindow * _window;
}
@property (nonatomic, retain) UIWindow * window;
- (BOOL)handleExternalURL:(id)arg1;
- (BOOL)application:(id)arg1 didFinishLaunchingWithOptions:(id)arg2;
- (BOOL)application:(id)arg1 handleOpenURL:(id)arg2;
- (BOOL)application:(id)arg1 openURL:(id)arg2 sourceApplication:(id)arg3 annotation:(id)arg4;
- (void)applicationDidEnterBackground:(id)arg1;
- (void)applicationWillTerminate:(id)arg1;
- (void)dealloc;
@end
