// LWKAppDelegate.
#import "LWKAppDelegate.h"
#import "BrowserViewController.h"
#import "LIBDiagnostics.h"
#import "LWKDeviceProfile.h"
#import "LWKEngine.h"
#import "LWKRuntimeMetrics.h"
#import "LWKStartPageBuilder.h"
#import "LWKURLResolver.h"

// automation commands are replayed once the first window is on screen, the page
// has to exist before handleExternalURL: can drive it
static const NSTimeInterval LWKAutomationLaunchDelay = 0.25;

static BOOL LWKExternalURLIsAutomation(NSURL *url)
{
    if (![[[url scheme] lowercaseString] isEqualToString:@"lightkit"])
        return NO;
    return [[[url host] lowercaseString] isEqualToString:@"automation"];
}

static NSURL *LWKBrowserURLFromExternalURL(NSURL *url)
{
    NSString *host;

    if (![[[url scheme] lowercaseString] isEqualToString:@"lightkit"])
        return nil;
    host = [[url host] lowercaseString];
    if ([host isEqualToString:@"start"])
        return [NSURL URLWithString:LWKStartPageURLString];
    if ([host isEqualToString:@"smoke"])
        return [NSURL URLWithString:LWKSmokeTestURLString];
    if ([host isEqualToString:@"open"])
        return [LWKURLResolver HTTPURLFromExternalOpenURL:url];
    return nil;
}

static BOOL LWKExternalURLIsLaunchOnly(NSURL *url)
{
    NSString *host;

    if (![[[url scheme] lowercaseString] isEqualToString:@"lightkit"])
        return NO;
    // lightkit://launch only brings the app forward, it carries no address
    host = [[[url host] lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return [host isEqualToString:@"launch"];
}

@implementation LWKAppDelegate

@synthesize window = _window;

- (BOOL)handleExternalURL:(id)url
{
    UIViewController *rootViewController = [[self window] rootViewController];

    if (LWKExternalURLIsAutomation(url)) {
        if (![rootViewController isKindOfClass:[BrowserViewController class]])
            return NO;
        return [(BrowserViewController *)rootViewController handleAutomationURL:url];
    }

    NSURL *browserURL = LWKBrowserURLFromExternalURL(url);
    if (browserURL != nil) {
        if (![rootViewController isKindOfClass:[BrowserViewController class]])
            return NO;
        return [(BrowserViewController *)rootViewController openBrowserURL:browserURL];
    }
    return LWKExternalURLIsLaunchOnly(url);
}

- (BOOL)application:(id)application didFinishLaunchingWithOptions:(id)launchOptions
{
    UIWindow *window;
    id<LWKEngine> engine;
    BrowserViewController *browserViewController;
    NSURL *launchURL;
    NSURL *browserURL;

    [LWKDeviceProfile configureEnvironmentFromDefaults];
    [LIBDiagnostics configureEnvironmentFromDefaults];
    LWKRuntimeMetricsRecordCheckpoint(1);

    window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    engine = LWKCreateEngine();
    browserViewController = [[BrowserViewController alloc] initWithEngine:engine];
    launchURL = [launchOptions objectForKey:UIApplicationLaunchOptionsURLKey];
    browserURL = LWKBrowserURLFromExternalURL(launchURL);
    if (browserURL != nil)
        [browserViewController openBrowserURL:browserURL];
    LWKRuntimeMetricsRecordCheckpoint(2);

    [engine release];
    [window setRootViewController:browserViewController];
    [browserViewController release];
    [self setWindow:window];
    [window release];
    [[self window] makeKeyAndVisible];
    LWKRuntimeMetricsRecordCheckpoint(3);

    if (LWKExternalURLIsAutomation(launchURL))
        [self performSelector:@selector(handleExternalURL:) withObject:launchURL afterDelay:LWKAutomationLaunchDelay];
    return YES;
}

- (BOOL)application:(id)application handleOpenURL:(id)url
{
    return [self handleExternalURL:url];
}

- (BOOL)application:(id)application openURL:(id)url sourceApplication:(id)sourceApplication annotation:(id)annotation
{
    return [self handleExternalURL:url];
}

- (void)applicationDidEnterBackground:(id)application
{
    LWKRuntimeMetricsFlush();
    [LIBDiagnostics flushPersistentLog];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)applicationWillTerminate:(id)application
{
    LWKRuntimeMetricsFlush();
    [LIBDiagnostics flushPersistentLog];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)dealloc
{
    [_window release];
    [super dealloc];
}

@end
