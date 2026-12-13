// LWKWebKitLegacyEngine.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wincompatible-property-type"

#import "LWKEngine.h"
#import "LWKPage.h"
#import "LWKPageAutomation.h"
#import "LWKWebKitLegacyEngine.h"
#import "LIBWebViewHost.h"

#pragma clang diagnostic pop

@implementation LWKWebKitLegacyEngine

- (id)newPage
{
    return [[LIBWebViewHost alloc] initWithFrame:CGRectZero];
}

- (void)releaseMemoryAfterDiscardingPages
{
    [LIBWebViewHost releaseMemoryAfterDiscardingPage];
}

@end

id<LWKEngine> LWKCreateEngine(void)
{
    return [[LWKWebKitLegacyEngine alloc] init];
}
