// LWKStartPageBuilder.
#import "LWKStartPageBuilder.h"
#import "LWKBrowserDataStore.h"
#include <CoreFoundation/CoreFoundation.h>

NSString *const LWKStartPageURLString = @"about:lightkit";
NSString *const LWKSmokeTestURLString = @"about:lightkit-smoke";
NSString *const LWKLegacySmokeTestURLString = @"about:legacy-ios-smoke";
NSString *const LWKLightweightSmokeTestURLString = @"about:lightweight-smoke";

BOOL LWKIsStartPageURL(NSURL *url)
{
    return [[[url absoluteString] lowercaseString] isEqualToString:LWKStartPageURLString];
}

BOOL LWKIsSmokeTestURL(NSURL *url)
{
    NSString *string = [[url absoluteString] lowercaseString];

    if ([string isEqualToString:LWKSmokeTestURLString])
        return YES;
    if ([string isEqualToString:LWKLightweightSmokeTestURLString])
        return YES;
    return [string isEqualToString:LWKLegacySmokeTestURLString];
}

static NSString *LWKBase64EncodedString(NSData *data)
{
    static const char alphabet[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    const unsigned char *bytes = [data bytes];
    NSUInteger length = [data length];
    NSMutableData *encoded;
    unsigned char *output;
    NSUInteger inputIndex;
    NSUInteger outputIndex;
    NSUInteger remaining;

    if (length == 0)
        return @"";
    encoded = [NSMutableData dataWithLength:4 * ((length + 2) / 3)];
    output = [encoded mutableBytes];
    inputIndex = 0;
    outputIndex = 0;
    while (inputIndex < length) {
        unsigned int b0;
        unsigned int b1;
        unsigned int b2;
        unsigned int triple;

        remaining = length - inputIndex;
        b0 = bytes[inputIndex++];
        b1 = (remaining > 1) ? bytes[inputIndex++] : 0;
        b2 = (remaining > 2) ? bytes[inputIndex++] : 0;
        triple = (b0 << 16) | (b1 << 8) | b2;
        output[outputIndex++] = alphabet[b0 >> 2];
        output[outputIndex++] = alphabet[(triple >> 12) & 0x3f];
        output[outputIndex++] = (remaining > 1) ? alphabet[(triple >> 6) & 0x3f] : '=';
        output[outputIndex++] = (remaining > 2) ? alphabet[triple & 0x3f] : '=';
    }
    return [[[NSString alloc] initWithData:encoded encoding:NSASCIIStringEncoding] autorelease];
}

static NSString *LWKHTMLEscapedString(NSString *string)
{
    NSMutableString *escaped;
    NSUInteger length;

    if ([string length] == 0)
        return @"";
    escaped = [[string mutableCopy] autorelease];
    length = [escaped length];
    [escaped replaceOccurrencesOfString:@"&" withString:@"&amp;" options:0 range:NSMakeRange(0, length)];
    length = [escaped length];
    [escaped replaceOccurrencesOfString:@"<" withString:@"&lt;" options:0 range:NSMakeRange(0, length)];
    length = [escaped length];
    [escaped replaceOccurrencesOfString:@">" withString:@"&gt;" options:0 range:NSMakeRange(0, length)];
    length = [escaped length];
    [escaped replaceOccurrencesOfString:@"\"" withString:@"&quot;" options:0 range:NSMakeRange(0, length)];
    length = [escaped length];
    [escaped replaceOccurrencesOfString:@"'" withString:@"&#39;" options:0 range:NSMakeRange(0, length)];
    return escaped;
}

static NSString *LWKFavoriteMarkup(NSDictionary *bookmark)
{
    NSString *urlString = [bookmark objectForKey:@"URL"];
    NSURL *url = [NSURL URLWithString:urlString];
    NSString *host;
    NSString *title;
    NSData *previewData;
    NSString *previewMarkup;

    if ([urlString length] == 0 || url == nil)
        return @"";
    host = [url host];
    title = [bookmark objectForKey:@"Title"];
    if ([title length] == 0 || [title isEqualToString:urlString])
        title = ([host length] == 0) ? urlString : host;

    previewData = [[LWKBrowserDataStore sharedStore] previewDataForBookmarkEntry:bookmark];
    if ([previewData length] == 0) {
        NSString *label = ([host length] == 0) ? title : host;
        previewMarkup = [NSString stringWithFormat:@"<span class=\"preview-placeholder\">%@</span>",
                         LWKHTMLEscapedString(label)];
    } else {
        previewMarkup = [NSString stringWithFormat:@"<img src=\"data:image/jpeg;base64,%@\" alt=\"\">",
                         LWKBase64EncodedString(previewData)];
    }
    return [NSString stringWithFormat:@"<div class=\"favorite\"><a href=\"%@\"><span class=\"preview\">%@</span><span class=\"favorite-title\">%@</span></a></div>",
            LWKHTMLEscapedString(urlString), previewMarkup, LWKHTMLEscapedString(title)];
}

@implementation LWKStartPageBuilder

+ (id)HTMLString
{
    NSString *path = [[NSBundle mainBundle] pathForResource:@"LightKitStartPage" ofType:@"html"];
    NSString *page = nil;
    NSMutableString *favorites;
    NSArray *bookmarks;
    NSUInteger count;
    NSUInteger index;

    if (path != nil)
        page = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];
    if ([page length] == 0)
        return nil;

    favorites = [NSMutableString string];
    bookmarks = [[LWKBrowserDataStore sharedStore] bookmarks];
    count = [bookmarks count];
    if (count > 8)
        count = 8;
    for (index = 0; index < count; index++)
        [favorites appendString:LWKFavoriteMarkup([bookmarks objectAtIndex:index])];
    if ([favorites length] == 0)
        [favorites appendString:@"<p class=\"empty\">Bookmarks you save will appear here.</p>"];
    return [page stringByReplacingOccurrencesOfString:@"<!-- LIGHTKIT_FAVORITES -->" withString:favorites];
}

@end
