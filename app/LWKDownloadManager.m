// LWKDownloadManager.
#import "LWKDownloadManager.h"
#import "LWKDownloadItem.h"
#include <stdlib.h>
#include <CoreFoundation/CoreFoundation.h>

NSString *const LWKDownloadManagerDidChangeNotification = @"LWKDownloadManagerDidChangeNotification";

// keep at most this many entries on disk, in-progress ones are never trimmed
static const NSUInteger LWKDownloadHistoryLimit = 100;
static const NSTimeInterval LWKDownloadProgressNotificationInterval = 0.25;

static LWKDownloadManager *sharedManager = nil;

@implementation LWKDownloadManager

@synthesize downloads = _downloads;

+ (id)sharedManager
{
    @synchronized(self) {
        if (sharedManager == nil)
            sharedManager = [[self alloc] init];
    }
    return sharedManager;
}

- (id)init
{
    self = [super init];
    if (self) {
        NSArray *directory;
        NSString *documents;
        NSString *library;
        NSString *basePath;
        NSFileManager *fileManager = [NSFileManager defaultManager];

        directory = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
        documents = ([directory count] == 0) ? NSTemporaryDirectory() : [directory objectAtIndex:0];
        _downloadDirectory = [[documents stringByAppendingPathComponent:@"Downloads"] copy];
        [fileManager createDirectoryAtPath:_downloadDirectory withIntermediateDirectories:YES attributes:nil error:NULL];

        directory = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES);
        library = ([directory count] == 0) ? NSTemporaryDirectory() : [directory objectAtIndex:0];
        basePath = [library stringByAppendingPathComponent:@"LightweightBrowser"];
        [fileManager createDirectoryAtPath:basePath withIntermediateDirectories:YES attributes:nil error:NULL];
        _metadataPath = [[basePath stringByAppendingPathComponent:@"Downloads.plist"] copy];

        _downloads = [[NSMutableArray alloc] init];
        [self load];
    }
    return self;
}

- (void)load
{
    NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfFile:_metadataPath];
    id version = [dictionary objectForKey:@"Version"];
    id storedDownloads;
    id storedDownload;

    if (![version isKindOfClass:[NSNumber class]] || [version integerValue] != 1)
        return;
    storedDownloads = [dictionary objectForKey:@"Downloads"];
    if (![storedDownloads isKindOfClass:[NSArray class]])
        return;
    for (storedDownload in storedDownloads) {
        LWKDownloadItem *item;

        if (![storedDownload isKindOfClass:[NSDictionary class]])
            continue;
        item = [[LWKDownloadItem alloc] initWithDictionary:storedDownload];
        if ([item URL] != nil)
            [_downloads addObject:item];
        [item release];
    }
}

- (void)saveAndNotify
{
    NSMutableArray *representations;
    NSDictionary *dictionary;
    LWKDownloadItem *item;

    while ([_downloads count] > LWKDownloadHistoryLimit) {
        item = [_downloads lastObject];
        if ([item state] == 1)
            break;
        [_downloads removeLastObject];
    }

    representations = [NSMutableArray arrayWithCapacity:[_downloads count]];
    for (item in _downloads)
        [representations addObject:[item dictionaryRepresentation]];

    dictionary = [NSDictionary dictionaryWithObjectsAndKeys:
                  [NSNumber numberWithInteger:1], @"Version",
                  representations, @"Downloads",
                  nil];
    [dictionary writeToFile:_metadataPath atomically:YES];
    [[NSNotificationCenter defaultCenter] postNotificationName:LWKDownloadManagerDidChangeNotification object:self];
}

- (void)notifyProgressIfNeeded
{
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];

    if (now - _lastProgressNotificationTime < LWKDownloadProgressNotificationInterval)
        return;
    _lastProgressNotificationTime = now;
    [[NSNotificationCenter defaultCenter] postNotificationName:LWKDownloadManagerDidChangeNotification object:self];
}

- (id)filenameFromContentDispositionQueryParameter:(id)url
{
    NSString *query = [url query];
    NSString *component;

    if ([query length] == 0)
        return nil;
    for (component in [query componentsSeparatedByString:@"&"]) {
        NSRange equals = [component rangeOfString:@"="];
        NSString *key;
        NSString *value;
        NSString *decoded;
        NSRange filename;
        NSRange terminator;

        if (equals.location == NSNotFound)
            continue;
        key = [component substringToIndex:equals.location];
        if ([key rangeOfString:@"content-disposition" options:NSCaseInsensitiveSearch].location == NSNotFound)
            continue;

        value = [component substringFromIndex:equals.location + equals.length];
        value = [value stringByReplacingOccurrencesOfString:@"+" withString:@" "];
        decoded = [(NSString *)CFURLCreateStringByReplacingPercentEscapesUsingEncoding(kCFAllocatorDefault,
                                                                                       (CFStringRef)value,
                                                                                       CFSTR(""),
                                                                                       kCFStringEncodingUTF8) autorelease];
        if (decoded == nil)
            decoded = value;

        filename = [decoded rangeOfString:@"filename=" options:NSCaseInsensitiveSearch];
        if (filename.location == NSNotFound)
            continue;
        value = [decoded substringFromIndex:filename.location + filename.length];
        terminator = [value rangeOfString:@";"];
        if (terminator.location != NSNotFound)
            value = [value substringToIndex:terminator.location];
        value = [value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if ([value length] > 1 && [value hasPrefix:@"\""] && [value hasSuffix:@"\""])
            value = [value substringWithRange:NSMakeRange(1, [value length] - 2)];
        if ([value length] != 0)
            return value;
    }
    return nil;
}

- (id)safeFilename:(id)suggestedFilename forURL:(id)url
{
    NSString *filename = ([suggestedFilename length] == 0) ? nil : [suggestedFilename lastPathComponent];

    if ([filename length] == 0)
        filename = [self filenameFromContentDispositionQueryParameter:url];
    if ([filename length] == 0)
        filename = [[url path] lastPathComponent];
    if ([filename length] == 0)
        filename = @"download";

    filename = [filename stringByReplacingOccurrencesOfString:@"/" withString:@"_"];
    filename = [filename stringByReplacingOccurrencesOfString:@":" withString:@"_"];
    if ([filename isEqualToString:@"."] || [filename isEqualToString:@".."])
        filename = @"download";
    return filename;
}

- (id)uniqueDestinationPathForFilename:(id)filename
{
    NSString *path = [_downloadDirectory stringByAppendingPathComponent:filename];
    NSString *extension;
    NSString *baseName;
    NSUInteger suffix;

    if (![[NSFileManager defaultManager] fileExistsAtPath:path])
        return path;

    extension = [filename pathExtension];
    baseName = [filename stringByDeletingPathExtension];
    for (suffix = 2; suffix < 10000; suffix++) {
        NSString *candidate;

        if ([extension length] == 0)
            candidate = [NSString stringWithFormat:@"%@-%u", baseName, (unsigned int)suffix];
        else
            candidate = [NSString stringWithFormat:@"%@-%u.%@", baseName, (unsigned int)suffix, extension];
        path = [_downloadDirectory stringByAppendingPathComponent:candidate];
        if (![[NSFileManager defaultManager] fileExistsAtPath:path])
            return path;
    }
    return [_downloadDirectory stringByAppendingPathComponent:[NSString stringWithFormat:@"%u-%@", arc4random(), filename]];
}

- (id)startDownloadFromURL:(id)url suggestedFilename:(id)suggestedFilename
{
    NSString *scheme;
    LWKDownloadItem *download;

    if (url == nil) {
        return nil;
    }
    scheme = [[url scheme] lowercaseString];
    if (![scheme isEqualToString:@"http"] && ![scheme isEqualToString:@"https"])
        return nil;

    download = [[LWKDownloadItem alloc] init];
    [download setIdentifier:[NSString stringWithFormat:@"%.0f-%u",
                             [[NSDate date] timeIntervalSince1970] * 1000.0,
                             arc4random()]];
    [download setURL:url];
    [download setFilename:[self safeFilename:suggestedFilename forURL:url]];
    [download setState:0];
    [_downloads insertObject:download atIndex:0];
    [self beginDownload:download];
    [download autorelease];
    return download;
}

- (void)beginDownload:(LWKDownloadItem *)download
{
    NSURLRequest *request;
    NSURLConnection *connection;

    if (download == nil || [download URL] == nil)
        return;

    [self closeTemporaryFileForDownload:download removeFile:YES];
    [[download connection] cancel];
    [download setConnection:nil];
    [download setDestinationPath:nil];
    [download setErrorDescription:nil];
    [download setReceivedBytes:0];
    [download setExpectedBytes:0];
    [download setState:1];

    request = [NSURLRequest requestWithURL:[download URL]
                               cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                           timeoutInterval:60.0];
    connection = [[NSURLConnection alloc] initWithRequest:request delegate:self startImmediately:NO];
    [download setConnection:connection];
    [connection release];
    [[download connection] start];
    [self saveAndNotify];
}

- (id)downloadForConnection:(id)connection
{
    LWKDownloadItem *download;

    for (download in _downloads) {
        if ([download connection] == connection)
            return download;
    }
    return nil;
}

- (void)closeTemporaryFileForDownload:(LWKDownloadItem *)download removeFile:(BOOL)removeFile
{
    [[download fileHandle] closeFile];
    [download setFileHandle:nil];
    if (removeFile && [[download temporaryPath] length] != 0)
        [[NSFileManager defaultManager] removeItemAtPath:[download temporaryPath] error:NULL];
    [download setTemporaryPath:nil];
}

- (void)connection:(id)connection didReceiveResponse:(id)response
{
    LWKDownloadItem *download = [self downloadForConnection:connection];

    if (download == nil)
        return;

    [self closeTemporaryFileForDownload:download removeFile:YES];
    [download setFilename:[self safeFilename:[response suggestedFilename] forURL:[download URL]]];
    [download setDestinationPath:[self uniqueDestinationPathForFilename:[download filename]]];
    [download setTemporaryPath:[[download destinationPath] stringByAppendingString:@".part"]];
    [download setExpectedBytes:[response expectedContentLength]];
    [download setReceivedBytes:0];

    if (![[NSFileManager defaultManager] createFileAtPath:[download temporaryPath] contents:nil attributes:nil]) {
        [connection cancel];
        [download setConnection:nil];
        [download setState:3];
        [download setErrorDescription:@"Could not create destination file"];
        [self saveAndNotify];
        return;
    }

    [download setFileHandle:[NSFileHandle fileHandleForWritingAtPath:[download temporaryPath]]];
    if ([download fileHandle] == nil) {
        [connection cancel];
        [download setConnection:nil];
        [download setState:3];
        [download setErrorDescription:@"Could not open destination file"];
        [self closeTemporaryFileForDownload:download removeFile:YES];
    }
    [self saveAndNotify];
}

- (void)connection:(id)connection didReceiveData:(id)data
{
    LWKDownloadItem *download = [self downloadForConnection:connection];

    if (download == nil || [download state] != 1)
        return;
    [[download fileHandle] writeData:data];
    [download setReceivedBytes:[download receivedBytes] + (long long)[data length]];
    [self notifyProgressIfNeeded];
}

- (void)connection:(id)connection didFailWithError:(id)error
{
    LWKDownloadItem *download = [self downloadForConnection:connection];

    if (download == nil)
        return;
    [download setConnection:nil];
    [download setState:3];
    [download setErrorDescription:[error localizedDescription]];
    [self closeTemporaryFileForDownload:download removeFile:YES];
    [self saveAndNotify];
}

- (void)connectionDidFinishLoading:(id)connection
{
    LWKDownloadItem *download = [self downloadForConnection:connection];
    NSError *error = nil;

    if (download == nil)
        return;

    [[download fileHandle] closeFile];
    [download setFileHandle:nil];
    if (![[NSFileManager defaultManager] moveItemAtPath:[download temporaryPath]
                                                toPath:[download destinationPath]
                                                 error:&error]) {
        [download setState:3];
        [download setErrorDescription:[error localizedDescription]];
        [[NSFileManager defaultManager] removeItemAtPath:[download temporaryPath] error:NULL];
    } else {
        [download setState:2];
    }
    [download setTemporaryPath:nil];
    [download setConnection:nil];
    [self saveAndNotify];
}

- (void)cancelDownload:(LWKDownloadItem *)download
{
    if (download == nil || [download state] != 1)
        return;
    [[download connection] cancel];
    [download setConnection:nil];
    [self closeTemporaryFileForDownload:download removeFile:YES];
    [download setState:4];
    [download setErrorDescription:nil];
    [self saveAndNotify];
}

- (void)retryDownload:(LWKDownloadItem *)download
{
    if (download == nil)
        return;
    if ([download state] != 3 && [download state] != 4)
        return;
    [self beginDownload:download];
}

- (void)removeDownload:(LWKDownloadItem *)download
{
    NSUInteger index;

    if (download == nil)
        return;
    index = [_downloads indexOfObject:download];
    if (index == NSNotFound)
        return;

    if ([download state] == 1)
        [self cancelDownload:download];
    [self closeTemporaryFileForDownload:download removeFile:YES];
    [_downloads removeObjectAtIndex:index];
    [self saveAndNotify];
}

- (void)clearFinishedDownloads
{
    NSUInteger index = 0;

    while (index < [_downloads count]) {
        LWKDownloadItem *download = [_downloads objectAtIndex:index];

        if ([download state] == 1 || [download state] == 0)
            index++;
        else
            [_downloads removeObjectAtIndex:index];
    }
    [self saveAndNotify];
}

- (void)dealloc
{
    LWKDownloadItem *download;

    for (download in _downloads)
        [[download connection] cancel];
    [_downloadDirectory release];
    [_metadataPath release];
    [_downloads release];
    [super dealloc];
}

@end
