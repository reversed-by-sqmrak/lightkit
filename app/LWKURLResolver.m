// LWKURLResolver.
#import "LWKURLResolver.h"
#import "LWKStartPageBuilder.h"
#include <CoreFoundation/CoreFoundation.h>

// query values are percent decoded once, invalid escapes leave the raw value untouched
static NSString *LWKDecodedURLQueryComponent(NSString *component)
{
    return [(NSString *)CFURLCreateStringByReplacingPercentEscapesUsingEncoding(kCFAllocatorDefault,
                                                                                (CFStringRef)component,
                                                                                CFSTR(""),
                                                                                kCFStringEncodingUTF8) autorelease];
}

static NSURL *LWKValidatedHTTPURL(NSString *string)
{
    NSURL *url;
    NSString *scheme;

    if ([string length] == 0 || [string length] > 0x2000)
        return nil;
    url = [NSURL URLWithString:string];
    scheme = [[url scheme] lowercaseString];
    if (![scheme isEqualToString:@"http"] && ![scheme isEqualToString:@"https"])
        return nil;
    if ([[url host] length] == 0)
        return nil;
    return url;
}

static NSString *LWKEscapedSearchQuery(NSString *query)
{
    return [(NSString *)CFURLCreateStringByAddingPercentEscapes(kCFAllocatorDefault,
                                                                (CFStringRef)query,
                                                                NULL,
                                                                CFSTR("!*'();:@&=+$,/?%#[]"),
                                                                kCFStringEncodingUTF8) autorelease];
}

// decides whether the typed text can be turned into a host by prepending a scheme
static BOOL LWKInputResemblesHost(NSString *input)
{
    NSCharacterSet *whitespace = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    NSString *lowercase;
    NSUInteger localhostLength;
    unichar separator;

    if ([input rangeOfCharacterFromSet:whitespace].location != NSNotFound)
        return NO;
    if ([input rangeOfString:@"@"].location != NSNotFound)
        return NO;
    if ([input hasPrefix:@"//"])
        return YES;
    if ([input rangeOfString:@"://" options:NSCaseInsensitiveSearch].location != NSNotFound)
        return NO;
    if ([input rangeOfString:@"."].location != NSNotFound)
        return YES;
    if ([input hasPrefix:@"["] && [input rangeOfString:@"]"].location != NSNotFound)
        return YES;

    lowercase = [input lowercaseString];
    if (![lowercase hasPrefix:@"localhost"])
        return NO;
    localhostLength = [@"localhost" length];
    if ([lowercase length] == localhostLength)
        return YES;
    separator = [lowercase characterAtIndex:localhostLength];
    if (separator == ':')
        return YES;
    if (separator == '/')
        return YES;
    if (separator == '?')
        return YES;
    return separator == '#';
}

@implementation LWKURLResolver

+ (id)HTTPURLFromExternalOpenURL:(id)url
{
    NSArray *components;
    NSString *component;

    if (![[[url scheme] lowercaseString] isEqualToString:@"lightkit"])
        return nil;
    if (![[[url host] lowercaseString] isEqualToString:@"open"])
        return nil;

    components = [[url query] componentsSeparatedByString:@"&"];
    for (component in components) {
        NSRange equals = [component rangeOfString:@"="];

        if (equals.location == NSNotFound)
            continue;
        if (![LWKDecodedURLQueryComponent([component substringToIndex:equals.location]) isEqualToString:@"url"])
            continue;
        return LWKValidatedHTTPURL(LWKDecodedURLQueryComponent([component substringFromIndex:equals.location + equals.length]));
    }
    return nil;
}

+ (id)defaultSearchURLTemplate
{
    return @"https://duckduckgo.com/?q=%@";
}

+ (BOOL)isValidSearchURLTemplate:(id)template
{
    NSString *trimmed;
    NSString *probe;

    trimmed = [template stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([trimmed length] == 0)
        return NO;
    if ([trimmed rangeOfString:@"%@"].location == NSNotFound)
        return NO;
    probe = [trimmed stringByReplacingOccurrencesOfString:@"%@" withString:@"lightkit-search-test"];
    return LWKValidatedHTTPURL(probe) != nil;
}

+ (id)searchURLTemplate
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *template = [defaults stringForKey:@"LightKitSearchURLTemplate"];

    if ([template length] == 0) {
        template = [defaults stringForKey:@"LightweightSearchURLTemplate"];
        if ([template length] != 0) {
            [defaults setObject:template forKey:@"LightKitSearchURLTemplate"];
            [defaults removeObjectForKey:@"LightweightSearchURLTemplate"];
        }
    }
    if (![self isValidSearchURLTemplate:template])
        return [self defaultSearchURLTemplate];
    return template;
}

+ (void)setSearchURLTemplate:(id)template
{
    NSString *trimmed = [template stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSUserDefaults *defaults;

    if (![self isValidSearchURLTemplate:trimmed])
        return;
    defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:trimmed forKey:@"LightKitSearchURLTemplate"];
    [defaults synchronize];
}

+ (void)resetSearchURLTemplate
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

    [defaults removeObjectForKey:@"LightKitSearchURLTemplate"];
    [defaults removeObjectForKey:@"LightweightSearchURLTemplate"];
    [defaults synchronize];
}

+ (id)searchURLForQuery:(id)query
{
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *escaped;
    NSString *template;

    if ([trimmed length] == 0)
        return nil;
    escaped = LWKEscapedSearchQuery(trimmed);
    if (escaped == nil)
        return nil;
    template = [self searchURLTemplate];
    return LWKValidatedHTTPURL([template stringByReplacingOccurrencesOfString:@"%@" withString:escaped]);
}

+ (id)URLFromUserInput:(id)input
{
    NSString *trimmed = [input stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSURL *url;
    NSString *scheme;

    if ([trimmed length] == 0)
        return nil;
    url = [NSURL URLWithString:trimmed];
    if (LWKIsStartPageURL(url) || LWKIsSmokeTestURL(url))
        return url;

    scheme = [[url scheme] lowercaseString];
    if (([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"]) && [[url host] length] != 0)
        return url;

    if (LWKInputResemblesHost(trimmed)) {
        NSString *candidate;
        NSURL *httpURL;

        if ([trimmed hasPrefix:@"//"])
            candidate = [@"http:" stringByAppendingString:trimmed];
        else
            candidate = [@"http://" stringByAppendingString:trimmed];
        httpURL = [NSURL URLWithString:candidate];
        if ([[httpURL host] length] != 0)
            return httpURL;
    }
    return [self searchURLForQuery:trimmed];
}

@end
