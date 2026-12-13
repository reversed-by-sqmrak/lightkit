// LWKBrowserDataStore.
#import "LWKCommon.h"

@interface LWKBrowserDataStore : NSObject
{
    NSString * _path;
    NSString * _previewDirectory;
    NSMutableArray * _bookmarks;
    NSMutableArray * _history;
}
@property (nonatomic, readonly) NSArray * bookmarks;
@property (nonatomic, readonly) NSArray * history;
+ (id)sharedStore;
- (id)init;
- (void)load;
- (void)save;
- (void)recordVisitToURL:(id)arg1 title:(id)arg2;
- (NSUInteger)indexOfBookmarkForURLString:(id)arg1;
- (BOOL)hasBookmarkForURL:(id)arg1;
- (id)previewPathForFilename:(id)arg1;
- (id)previewDataForBookmarkEntry:(id)arg1;
- (id)newPreviewFilename;
- (void)addBookmarkForURL:(id)arg1 title:(id)arg2;
- (void)addBookmarkForURL:(id)arg1 title:(id)arg2 previewData:(id)arg3;
- (void)updateBookmarkForURL:(id)arg1 title:(id)arg2 previewData:(id)arg3;
- (void)upsertBookmarkForURL:(id)arg1 title:(id)arg2 previewData:(id)arg3 createIfMissing:(BOOL)arg4;
- (void)removeBookmarkAtIndex:(NSUInteger)arg1;
- (void)clearHistory;
- (void)dealloc;
// posted on the main thread after bookmarks change
extern NSString *const LWKBrowserDataStoreBookmarksDidChangeNotification;
@end
