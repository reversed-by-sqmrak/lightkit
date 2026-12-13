// LibraryViewController.
#import "LWKCommon.h"

@interface LibraryViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
{
    BrowserViewController * _browserViewController;
    UISegmentedControl * _modeControl;
    UITableView * _tableView;
    UIToolbar * _toolbar;
    UIBarButtonItem * _bookmarkItem;
    UIBarButtonItem * _clearItem;
    NSInteger _pendingMode;
}
@property (nonatomic, assign) BrowserViewController * browserViewController;
- (id)init;
- (void)selectDownloadsMode;
- (id)newModeControl;
- (void)loadView;
- (void)viewDidLayoutSubviews;
- (id)visibleEntries;
- (void)viewWillAppear:(BOOL)arg1;
- (NSInteger)tableView:(id)arg1 numberOfRowsInSection:(NSInteger)arg2;
- (id)tableView:(id)arg1 cellForRowAtIndexPath:(id)arg2;
- (void)tableView:(id)arg1 didSelectRowAtIndexPath:(id)arg2;
- (id)downloadAccessoryButtonWithGlyph:(id)arg1 tag:(NSInteger)arg2 action:(SEL)arg3;
- (void)cancelDownloadAccessoryTapped:(id)arg1;
- (void)retryDownloadAccessoryTapped:(id)arg1;
- (BOOL)tableView:(id)arg1 canEditRowAtIndexPath:(id)arg2;
- (void)tableView:(id)arg1 commitEditingStyle:(NSInteger)arg2 forRowAtIndexPath:(id)arg3;
- (void)addBookmark:(id)arg1;
- (void)close:(id)arg1;
- (void)clearHistory:(id)arg1;
- (void)modeChanged:(id)arg1;
- (void)updateToolbar;
- (void)downloadsChanged:(id)arg1;
- (void)viewDidUnload;
- (void)dealloc;
@end
