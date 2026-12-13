// LWKDownloadManager.
#import "LWKCommon.h"

@interface LWKDownloadManager : NSObject
{
    NSString * _downloadDirectory;
    NSString * _metadataPath;
    NSMutableArray * _downloads;
    double _lastProgressNotificationTime;
}
@property (nonatomic, readonly) NSArray * downloads;
+ (id)sharedManager;
- (id)init;
- (void)load;
- (void)saveAndNotify;
- (void)notifyProgressIfNeeded;
- (id)filenameFromContentDispositionQueryParameter:(id)arg1;
- (id)safeFilename:(id)arg1 forURL:(id)arg2;
- (id)uniqueDestinationPathForFilename:(id)arg1;
- (id)startDownloadFromURL:(id)arg1 suggestedFilename:(id)arg2;
- (void)beginDownload:(id)arg1;
- (id)downloadForConnection:(id)arg1;
- (void)closeTemporaryFileForDownload:(id)arg1 removeFile:(BOOL)arg2;
- (void)connection:(id)arg1 didReceiveResponse:(id)arg2;
- (void)connection:(id)arg1 didReceiveData:(id)arg2;
- (void)connection:(id)arg1 didFailWithError:(id)arg2;
- (void)connectionDidFinishLoading:(id)arg1;
- (void)cancelDownload:(id)arg1;
- (void)retryDownload:(id)arg1;
- (void)removeDownload:(id)arg1;
- (void)clearFinishedDownloads;
- (void)dealloc;
// posted on the main thread when downloads or their progress change
extern NSString *const LWKDownloadManagerDidChangeNotification;
@end
