// LWKBrowserDataStore.
#import "LWKBrowserDataStore.h"
#include <CoreFoundation/CoreFoundation.h>

NSString *const LWKBrowserDataStoreBookmarksDidChangeNotification = @"LWKBrowserDataStoreBookmarksDidChangeNotification";

static LWKBrowserDataStore *sharedStore = nil;

// only http(s) pages with a host belong in bookmarks and history
static BOOL LWKIsPersistableWebURL(NSURL *url)
{
    NSString *scheme = [[url scheme] lowercaseString];

    if (![scheme isEqualToString:@"http"] && ![scheme isEqualToString:@"https"])
        return NO;
    return [[url host] length] != 0;
}

@implementation LWKBrowserDataStore

@synthesize bookmarks = _bookmarks;
@synthesize history = _history;

+ (id)sharedStore
{
    @synchronized(self) {
        if (sharedStore == nil)
            sharedStore = [[self alloc] init];
    }
    return sharedStore;
}

- (id)init
{
    self = [super init];
    if (self) {
        NSArray *directories = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES);
        NSString *library = ([directories count] == 0) ? NSTemporaryDirectory() : [directories objectAtIndex:0];
        NSString *basePath = [library stringByAppendingPathComponent:@"LightweightBrowser"];
        NSFileManager *fileManager = [NSFileManager defaultManager];

        [fileManager createDirectoryAtPath:basePath withIntermediateDirectories:YES attributes:nil error:NULL];
        _path = [[basePath stringByAppendingPathComponent:@"BrowserData.plist"] copy];
        _previewDirectory = [[basePath stringByAppendingPathComponent:@"BookmarkPreviews"] copy];
        [fileManager createDirectoryAtPath:_previewDirectory withIntermediateDirectories:YES attributes:nil error:NULL];
        _bookmarks = [[NSMutableArray alloc] init];
        _history = [[NSMutableArray alloc] init];
        [self load];
    }
    return self;
}

- (void)load
{
    NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfFile:_path];
    id version = [dictionary objectForKey:@"Version"];
    id bookmarks;
    id history;

    if (![version isKindOfClass:[NSNumber class]] || [version integerValue] != 1)
        return;
    bookmarks = [dictionary objectForKey:@"Bookmarks"];
    history = [dictionary objectForKey:@"History"];
    if ([bookmarks isKindOfClass:[NSArray class]])
        [_bookmarks addObjectsFromArray:bookmarks];
    if ([history isKindOfClass:[NSArray class]])
        [_history addObjectsFromArray:history];
}

- (void)save
{
    NSDictionary *dictionary = [NSDictionary dictionaryWithObjectsAndKeys:
                                [NSNumber numberWithInteger:1], @"Version",
                                _bookmarks, @"Bookmarks",
                                _history, @"History",
                                nil];

    [dictionary writeToFile:_path atomically:YES];
}

- (void)recordVisitToURL:(id)url title:(id)title
{
    NSString *urlString;
    NSString *storedTitle;
    NSDictionary *entry;
    NSUInteger index;

    if (!LWKIsPersistableWebURL(url))
        return;
    urlString = [url absoluteString];
    index = 0;
    while (index < [_history count]) {
        if ([[[_history objectAtIndex:index] objectForKey:@"URL"] isEqualToString:urlString])
            [_history removeObjectAtIndex:index];
        else
            index++;
    }
    storedTitle = ([title length] == 0) ? urlString : title;
    entry = [NSDictionary dictionaryWithObjectsAndKeys:
             urlString, @"URL",
             storedTitle, @"Title",
             [NSDate date], @"Visited",
             nil];
    [_history insertObject:entry atIndex:0];
    if ([_history count] > 500)
        [_history removeObjectsInRange:NSMakeRange(500, [_history count] - 500)];
    [self save];
}

- (NSUInteger)indexOfBookmarkForURLString:(id)urlString{
    NSUInteger index;

    if ([urlString length] == 0)
        return (unsigned int)NSNotFound;
    for (index = 0; index < [_bookmarks count]; index++) {
        if ([[[_bookmarks objectAtIndex:index] objectForKey:@"URL"] isEqualToString:urlString])
            return (unsigned int)index;
    }
    return (unsigned int)NSNotFound;
}

- (BOOL)hasBookmarkForURL:(id)url
{
    if (!LWKIsPersistableWebURL(url))
        return NO;
    return [self indexOfBookmarkForURLString:[url absoluteString]] != (unsigned int)NSNotFound;
}

- (id)previewPathForFilename:(id)filename
{
    if (![filename isKindOfClass:[NSString class]] || [filename length] == 0)
        return nil;
    if (![[filename lastPathComponent] isEqualToString:filename])
        return nil;
    return [_previewDirectory stringByAppendingPathComponent:filename];
}

- (id)previewDataForBookmarkEntry:(id)entry
{
    NSString *filename = [entry objectForKey:@"PreviewFilename"];
    NSString *path = [self previewPathForFilename:filename];
    NSDictionary *attributes;
    NSNumber *size;
    unsigned long long bytes;

    if (path == nil)
        return nil;
    attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:NULL];
    size = [attributes objectForKey:NSFileSize];
    bytes = [size unsignedLongLongValue];
    if (bytes == 0 || bytes > 0x100000)
        return nil;
    return [NSData dataWithContentsOfFile:path];
}

- (id)newPreviewFilename
{
    CFUUIDRef uuid = CFUUIDCreate(kCFAllocatorDefault);
    CFStringRef uuidString;
    NSString *filename;

    if (uuid == NULL)
        return nil;
    uuidString = CFUUIDCreateString(kCFAllocatorDefault, uuid);
    CFRelease(uuid);
    if (uuidString == NULL)
        return nil;
    filename = [[(NSString *)uuidString stringByAppendingPathExtension:@"jpg"] copy];
    CFRelease(uuidString);
    return [filename autorelease];
}

- (void)addBookmarkForURL:(id)url title:(id)title
{
    [self addBookmarkForURL:url title:title previewData:nil];
}

- (void)addBookmarkForURL:(id)url title:(id)title previewData:(id)previewData
{
    [self upsertBookmarkForURL:url title:title previewData:previewData createIfMissing:YES];
}

- (void)updateBookmarkForURL:(id)url title:(id)title previewData:(id)previewData
{
    [self upsertBookmarkForURL:url title:title previewData:previewData createIfMissing:NO];
}

- (void)upsertBookmarkForURL:(id)url title:(id)title previewData:(id)previewData createIfMissing:(BOOL)createIfMissing
{
    NSString *urlString;
    unsigned int foundIndex;
    BOOL isNew;
    NSDictionary *existingEntry;
    NSMutableDictionary *entry;
    NSString *newTitle;
    BOOL changed;

    if (!LWKIsPersistableWebURL(url))
        return;
    urlString = [url absoluteString];
    foundIndex = [self indexOfBookmarkForURLString:urlString];
    isNew = (foundIndex == (unsigned int)NSNotFound);
    if (isNew && !createIfMissing)
        return;

    existingEntry = isNew ? nil : [_bookmarks objectAtIndex:foundIndex];
    if (existingEntry == nil) {
        entry = [NSMutableDictionary dictionaryWithObjectsAndKeys:
                 urlString, @"URL",
                 [NSDate date], @"Created",
                 nil];
    } else {
        entry = [[existingEntry mutableCopy] autorelease];
    }

    if ([title length] == 0)
        newTitle = [existingEntry objectForKey:@"Title"];
    else
        newTitle = title;
    if ([newTitle length] == 0)
        newTitle = urlString;

    changed = ![[entry objectForKey:@"Title"] isEqualToString:newTitle];
    if (changed)
        [entry setObject:newTitle forKey:@"Title"];
    changed = changed || isNew;

    if ([previewData length] != 0 && [previewData length] <= 0x100000) {
        NSString *filename = [entry objectForKey:@"PreviewFilename"];
        NSString *path = [self previewPathForFilename:filename];

        if (path == nil) {
            filename = [self newPreviewFilename];
            path = [self previewPathForFilename:filename];
        }
        if (path != nil && [previewData writeToFile:path options:NSDataWritingAtomic error:NULL]) {
            if (![[entry objectForKey:@"PreviewFilename"] isEqualToString:filename])
                [entry setObject:filename forKey:@"PreviewFilename"];
            changed = YES;
        }
    }

    if (changed) {
        if (isNew)
            [_bookmarks insertObject:entry atIndex:0];
        else
            [_bookmarks replaceObjectAtIndex:foundIndex withObject:entry];
        [self save];
        [[NSNotificationCenter defaultCenter] postNotificationName:LWKBrowserDataStoreBookmarksDidChangeNotification object:self];
    }
}

- (void)removeBookmarkAtIndex:(NSUInteger)index{
    NSString *path;

    if (index >= [_bookmarks count])
        return;
    path = [self previewPathForFilename:[[_bookmarks objectAtIndex:index] objectForKey:@"PreviewFilename"]];
    if (path != nil)
        [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
    [_bookmarks removeObjectAtIndex:index];
    [self save];
    [[NSNotificationCenter defaultCenter] postNotificationName:LWKBrowserDataStoreBookmarksDidChangeNotification object:self];
}

- (void)clearHistory
{
    [_history removeAllObjects];
    [self save];
}

- (void)dealloc
{
    [_path release];
    [_previewDirectory release];
    [_bookmarks release];
    [_history release];
    [super dealloc];
}

@end
