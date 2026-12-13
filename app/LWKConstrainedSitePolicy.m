// LWKConstrainedSitePolicy.
#import "LWKConstrainedSitePolicy.h"

static BOOL LWKPathHasPrefix(NSString *path, NSString *prefix)
{
    return [path hasPrefix:prefix];
}

static BOOL LWKHostMatchesDomain(NSString *host, NSString *domain)
{
    if ([host isEqualToString:domain])
        return YES;
    return [host hasSuffix:[@"." stringByAppendingString:domain]];
}

static BOOL LWKIsGoogleFirstPartyHost(NSString *host)
{
    if (LWKHostMatchesDomain(host, @"google.com"))
        return YES;
    return LWKHostMatchesDomain(host, @"gstatic.com");
}

@implementation LWKConstrainedSitePolicy

+ (BOOL)shouldBlockSubresourceURL:(id)url mainDocumentURL:(id)mainDocumentURL constrainedDevice:(BOOL)constrainedDevice
{
    NSString *subresourceScheme;
    NSString *mainScheme;
    NSString *subresourceHost;
    NSString *mainHost;
    NSString *path;

    if (!constrainedDevice || url == nil || mainDocumentURL == nil)
        return NO;
    if ([url isEqual:mainDocumentURL])
        return NO;

    subresourceScheme = [[url scheme] lowercaseString];
    mainScheme = [[mainDocumentURL scheme] lowercaseString];
    if (![subresourceScheme isEqualToString:@"http"] && ![subresourceScheme isEqualToString:@"https"])
        return NO;
    if (![mainScheme isEqualToString:@"http"] && ![mainScheme isEqualToString:@"https"])
        return NO;

    subresourceHost = [[url host] lowercaseString];
    mainHost = [[mainDocumentURL host] lowercaseString];
    path = [url path];
    if ([subresourceHost length] == 0 || [mainHost length] == 0)
        return NO;
    if ([path length] == 0)
        path = @"/";

    // recaptcha and google sign-in stay usable on third party pages, they are the login path
    if (!LWKIsGoogleFirstPartyHost(mainHost)) {
        if (([subresourceHost isEqualToString:@"www.google.com"] || [subresourceHost isEqualToString:@"www.gstatic.com"]) &&
            LWKPathHasPrefix(path, @"/recaptcha/"))
            return YES;
        if ([subresourceHost isEqualToString:@"accounts.google.com"] && LWKPathHasPrefix(path, @"/gsi/"))
            return YES;
    }

    if (LWKHostMatchesDomain(subresourceHost, @"doubleclick.net"))
        return YES;
    if (LWKHostMatchesDomain(subresourceHost, @"googlesyndication.com"))
        return YES;
    if (LWKHostMatchesDomain(subresourceHost, @"google-analytics.com"))
        return YES;
    if ([subresourceHost isEqualToString:@"www.googletagmanager.com"])
        return YES;

    if (LWKHostMatchesDomain(mainHost, @"reddit.com")) {
        if ([subresourceHost isEqualToString:@"id.rlcdn.com"] ||
            [subresourceHost isEqualToString:@"error-tracking.reddit.com"] ||
            [subresourceHost isEqualToString:@"w3-reporting.reddit.com"] ||
            [subresourceHost isEqualToString:@"alb.reddit.com"])
            return YES;
        if (LWKHostMatchesDomain(subresourceHost, @"redditstatic.com") &&
            LWKPathHasPrefix(path, @"/shreddit/sentry-"))
            return YES;
        if (LWKHostMatchesDomain(subresourceHost, @"reddit.com") &&
            (LWKPathHasPrefix(path, @"/svc/shreddit/update-recaptcha") ||
             LWKPathHasPrefix(path, @"/svc/shreddit/client-errors")))
            return YES;
        return NO;
    }

    if (LWKHostMatchesDomain(mainHost, @"youtube.com")) {
        if ([subresourceHost isEqualToString:@"www.google.com"] && LWKPathHasPrefix(path, @"/pagead/"))
            return YES;
        if (LWKHostMatchesDomain(subresourceHost, @"youtube.com") &&
            (LWKPathHasPrefix(path, @"/pagead/") ||
             [path isEqualToString:@"/generate_204"] ||
             [path isEqualToString:@"/ptracking"] ||
             LWKPathHasPrefix(path, @"/api/stats/") ||
             LWKPathHasPrefix(path, @"/youtubei/v1/log_event")))
            return YES;
        return NO;
    }
    return NO;
}

@end
