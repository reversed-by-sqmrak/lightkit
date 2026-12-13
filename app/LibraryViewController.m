// LibraryViewController.
#import "LibraryViewController.h"
#import "LWKPageDelegate.h"
#import "BrowserViewController.h"
#import "LWKBrowserDataStore.h"
#import "LWKDownloadItem.h"
#import "LWKDownloadManager.h"

#if __IPHONE_OS_VERSION_MAX_ALLOWED < 110000
@interface UIView (LWKSafeAreaInsets)
- (UIEdgeInsets)safeAreaInsets;
@end
#endif

@implementation LibraryViewController

- (id)init
{
    self = [super init];
    if (self) {
        [self setTitle:@"Library"];
        [self setContentSizeForViewInPopover:CGSizeMake(420.0f, 520.0f)];
        _pendingMode = -1;
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(downloadsChanged:)
                                                     name:LWKDownloadManagerDidChangeNotification
                                                   object:nil];
    }
    return self;
}

- (void)selectDownloadsMode
{
    _pendingMode = 2;
    if (_modeControl != nil) {
        [_modeControl setSelectedSegmentIndex:2];
        _pendingMode = -1;
        [self updateToolbar];
        [_tableView reloadData];
    }
}

- (id)newModeControl
{
    UISegmentedControl *control = [[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:@"Bookmarks", @"History", @"Downloads", nil]];
    [control setSegmentedControlStyle:UISegmentedControlStyleBar];
    [control setFrame:CGRectMake(0.0f, 0.0f, 250.0f, 30.0f)];
    [control addTarget:self action:@selector(modeChanged:) forControlEvents:UIControlEventValueChanged];
    return control;
}

- (void)loadView
{
    UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 460.0f)];
    [root setAutoresizingMask:UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight];

    _modeControl = [self newModeControl];
    [_modeControl setSelectedSegmentIndex:0];
    [[self navigationItem] setTitleView:_modeControl];

    _tableView = [[UITableView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 416.0f)
                                              style:UITableViewStylePlain];
    [_tableView setAutoresizingMask:UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight];
    [_tableView setDataSource:self];
    [_tableView setDelegate:self];
    [root addSubview:_tableView];

    _toolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0.0f, 416.0f, 320.0f, 44.0f)];
    [_toolbar setAutoresizingMask:UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleWidth];

    _bookmarkItem = [[UIBarButtonItem alloc] initWithTitle:@"Bookmark Page"
                                                    style:UIBarButtonItemStyleBordered
                                                   target:self
                                                   action:@selector(addBookmark:)];
    UIBarButtonItem *spacer = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace
                                                                             target:nil
                                                                             action:nil];
    _clearItem = [[UIBarButtonItem alloc] initWithTitle:@"Clear History"
                                                 style:UIBarButtonItemStyleBordered
                                                target:self
                                                action:@selector(clearHistory:)];
    UIBarButtonItem *closeItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                target:self
                                                                                action:@selector(close:)];
    [_toolbar setItems:[NSArray arrayWithObjects:_bookmarkItem, spacer, _clearItem, closeItem, nil]];
    [closeItem release];
    [spacer release];
    [root addSubview:_toolbar];

    [self setView:root];
    [root release];

    [self updateToolbar];
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];

    UIView *view = [self view];
    UIEdgeInsets insets = UIEdgeInsetsZero;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunguarded-availability-new"
    if ([view respondsToSelector:@selector(safeAreaInsets)]) {
        insets = [view safeAreaInsets];
    }
#pragma clang diagnostic pop
    if (insets.bottom > 0.0f) {
        float width = CGRectGetWidth([view bounds]);
        float height = CGRectGetHeight([view bounds]);
        float toolbarY = (height - insets.bottom) - 44.0f;
        [_toolbar setFrame:CGRectMake(0.0f, toolbarY, width, 44.0f)];
        [_tableView setFrame:CGRectMake(0.0f, 0.0f, width, toolbarY)];
    }
}

- (id)visibleEntries
{
    NSInteger mode = [_modeControl selectedSegmentIndex];
    if (mode == 2) {
        return [[LWKDownloadManager sharedManager] downloads];
    }
    LWKBrowserDataStore *store = [LWKBrowserDataStore sharedStore];
    if (mode == 1) {
        return [store history];
    }
    return [store bookmarks];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    [[self navigationItem] setRightBarButtonItem:nil animated:NO];

    NSInteger selected = _pendingMode < 0 ? [_modeControl selectedSegmentIndex] : _pendingMode;
    _pendingMode = -1;
    [_modeControl release];
    _modeControl = [self newModeControl];
    [_modeControl setSelectedSegmentIndex:selected];
    [[self navigationItem] setTitleView:_modeControl];
    [self updateToolbar];
    [_tableView reloadData];
}

- (NSInteger)tableView:(id)tableView numberOfRowsInSection:(NSInteger)section{
    return (int)[[self visibleEntries] count];
}

- (id)tableView:(id)tableView cellForRowAtIndexPath:(id)indexPath
{
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"LibraryEntry"];
    if (cell == nil) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle
                                       reuseIdentifier:@"LibraryEntry"] autorelease];
    }
    [cell setAccessoryView:nil];

    id entry = [[self visibleEntries] objectAtIndex:[indexPath row]];
    if ([_modeControl selectedSegmentIndex] == 2) {
        LWKDownloadItem *download = (LWKDownloadItem *)entry;
        [[cell textLabel] setText:[download filename]];
        [[cell detailTextLabel] setText:[download stateDescription]];
        [cell setAccessoryType:UITableViewCellAccessoryNone];
        int state = [download state];
        if (state == 1) {
            [cell setAccessoryView:[self downloadAccessoryButtonWithGlyph:@"\u2715"
                                                                      tag:(int)[indexPath row]
                                                                   action:@selector(cancelDownloadAccessoryTapped:)]];
        } else if (state == 3 || state == 4) {
            [cell setAccessoryView:[self downloadAccessoryButtonWithGlyph:@"\u21bb"
                                                                      tag:(int)[indexPath row]
                                                                   action:@selector(retryDownloadAccessoryTapped:)]];
        }
    } else {
        [[cell textLabel] setText:[entry objectForKey:@"Title"]];
        [[cell detailTextLabel] setText:[entry objectForKey:@"URL"]];
        [cell setAccessoryType:UITableViewCellAccessoryDisclosureIndicator];
    }
    return cell;
}

- (void)tableView:(id)tableView didSelectRowAtIndexPath:(id)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    id entry = [[self visibleEntries] objectAtIndex:[indexPath row]];
    if ([_modeControl selectedSegmentIndex] == 2) {
        int state = [(LWKDownloadItem *)entry state];
        if (state == 2) {
            [_browserViewController shareDownloadedFile:entry];
        } else if (state == 1) {
            [[LWKDownloadManager sharedManager] cancelDownload:entry];
        } else if (state == 3 || state == 4) {
            [[LWKDownloadManager sharedManager] retryDownload:entry];
        }
    } else {
        [_browserViewController loadURLFromLibrary:[NSURL URLWithString:[entry objectForKey:@"URL"]]];
    }
}

- (id)downloadAccessoryButtonWithGlyph:(id)glyph tag:(NSInteger)tag action:(SEL)action{
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setFrame:CGRectMake(0.0f, 0.0f, 30.0f, 30.0f)];
    [button setTitle:glyph forState:UIControlStateNormal];
    [[button titleLabel] setFont:[UIFont systemFontOfSize:18.0f]];
    UIColor *color = [UIColor colorWithRed:0.44f green:0.48f blue:0.53f alpha:1.0f];
    [button setTitleColor:color forState:UIControlStateNormal];
    [button setTitleColor:[color colorWithAlphaComponent:0.4f] forState:UIControlStateHighlighted];
    [button setTag:tag];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)cancelDownloadAccessoryTapped:(id)sender
{
    NSArray *entries = [self visibleEntries];
    NSUInteger row = (NSUInteger)[sender tag];
    if (row < [entries count]) {
        [[LWKDownloadManager sharedManager] cancelDownload:[entries objectAtIndex:row]];
    }
}

- (void)retryDownloadAccessoryTapped:(id)sender
{
    NSArray *entries = [self visibleEntries];
    NSUInteger row = (NSUInteger)[sender tag];
    if (row < [entries count]) {
        [[LWKDownloadManager sharedManager] retryDownload:[entries objectAtIndex:row]];
    }
}

- (BOOL)tableView:(id)tableView canEditRowAtIndexPath:(id)indexPath
{
    NSInteger mode = [_modeControl selectedSegmentIndex];
    return mode == 0 || mode == 2;
}

- (void)tableView:(id)tableView commitEditingStyle:(NSInteger)editingStyle forRowAtIndexPath:(id)indexPath{
    if (editingStyle != UITableViewCellEditingStyleDelete) {
        return;
    }
    if ([_modeControl selectedSegmentIndex] == 2) {
        NSArray *entries = [self visibleEntries];
        NSUInteger row = (NSUInteger)[indexPath row];
        if (row < [entries count]) {
            [[LWKDownloadManager sharedManager] removeDownload:[entries objectAtIndex:row]];
        }
    } else {
        [[LWKBrowserDataStore sharedStore] removeBookmarkAtIndex:[indexPath row]];
        [tableView reloadData];
    }
}

- (void)addBookmark:(id)sender
{
    [_browserViewController bookmarkCurrentPage];
    [_modeControl setSelectedSegmentIndex:0];
    [_tableView reloadData];
}

- (void)close:(id)sender
{
    [_browserViewController dismissAuxiliaryController];
}

- (void)clearHistory:(id)sender
{
    if ([_modeControl selectedSegmentIndex] == 2) {
        [[LWKDownloadManager sharedManager] clearFinishedDownloads];
    } else {
        [[LWKBrowserDataStore sharedStore] clearHistory];
        [_modeControl setSelectedSegmentIndex:1];
        [_tableView reloadData];
    }
}

- (void)modeChanged:(id)sender
{
    [self updateToolbar];
    [_tableView reloadData];
}

- (void)updateToolbar
{
    NSInteger mode = [_modeControl selectedSegmentIndex];
    [_bookmarkItem setEnabled:mode == 0];
    [_clearItem setEnabled:mode != 0];
    [_clearItem setTitle:(mode == 2 ? @"Clear Finished" : @"Clear History")];
}

- (void)downloadsChanged:(id)notification
{
    if ([_modeControl selectedSegmentIndex] == 2) {
        [_tableView reloadData];
    }
}

- (void)viewDidUnload
{
    [super viewDidUnload];
    [[self navigationItem] setTitleView:nil];
    [_modeControl release];
    _modeControl = nil;
    [_tableView setDataSource:nil];
    [_tableView setDelegate:nil];
    [_tableView release];
    _tableView = nil;
    [_toolbar release];
    _toolbar = nil;
    [_bookmarkItem release];
    _bookmarkItem = nil;
    [_clearItem release];
    _clearItem = nil;
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [[self navigationItem] setTitleView:nil];
    [_modeControl release];
    [_tableView setDataSource:nil];
    [_tableView setDelegate:nil];
    [_tableView release];
    [_toolbar release];
    [_bookmarkItem release];
    [_clearItem release];
    [super dealloc];
}

- (BrowserViewController *)browserViewController
{
    return _browserViewController;
}

- (void)setBrowserViewController:(BrowserViewController *)browserViewController
{
    _browserViewController = browserViewController;
}

@end
