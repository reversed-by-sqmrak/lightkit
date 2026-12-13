// BrowserViewController.
#import "LWKPageDelegate.h"
#import "LWKPageAutomation.h"
#import "BrowserViewController.h"
#import "BrowserTab.h"
#import "LIBDiagnostics.h"
#import "LWKDeviceProfile.h"
#import "LWKDownloadItem.h"
#import "LWKDownloadManager.h"
#import "LWKEngine.h"
#import "LWKPage.h"
#import "LWKProgressView.h"
#import "LWKRuntimeMetrics.h"
#import "LWKStartPageBuilder.h"
#import "LWKURLResolver.h"
#import "LWKBrowserDataStore.h"
#import "LibraryViewController.h"
#import "SettingsViewController.h"
#import "TabListViewController.h"
#import <QuartzCore/QuartzCore.h>
#import <dispatch/dispatch.h>
#import <dlfcn.h>
#import <math.h>
#import <unistd.h>

#if __IPHONE_OS_VERSION_MAX_ALLOWED < 110000
@interface UIView (LWKSafeAreaInsets)
- (UIEdgeInsets)safeAreaInsets;
@end
#endif

// padding selectors the legacy uitextfield exposes, guarded by respondsToSelector
@interface UITextField (LWKPrivatePadding)
- (void)setPaddingTop:(float)top;
- (void)setPaddingLeft:(float)left;
- (void)setPaddingRight:(float)right;
@end

BOOL isLaunchableURL(NSURL *url);
BOOL isRestorableURL(NSURL *url);
NSURL *defaultNewTabURL(void);
UIColor *LWKChromeGrayColor(void);
BOOL LWKIsIOS7OrLater(void);
BOOL shouldDiscardInactiveTabHosts(void);
NSString *LWKAutomationDirectory(void);
NSDictionary *LWKAutomationArgumentsFromURL(NSURL *url);
BOOL LWKAutomationIdentifierIsValid(NSString *identifier);
BOOL LWKAutomationParseCoordinate(NSString *string, float *outValue);
UIView *LWKAutomationFirstResponderInView(UIView *view);
NSData *LWKAutomationScreenPNGData(UIView *view, id *captureMethod);
NSString *LWKAutomationDecodedQueryComponent(CFStringRef string);

@implementation BrowserViewController

+ (NSUInteger)maximumTabCount
{
    return 4;
}

- (id)init
{
    return [self initWithEngine:nil];
}

- (id)initWithEngine:(id)engine
{
    self = [super init];
    if (self) {
        _engine = [engine retain];
        _tabs = [[NSMutableArray alloc] initWithCapacity:4];

        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(bookmarksChanged:)
                                                     name:LWKBrowserDataStoreBookmarksDidChangeNotification
                                                   object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(downloadsChanged:)
                                                     name:LWKDownloadManagerDidChangeNotification
                                                   object:nil];

        NSDictionary *environment = [[NSProcessInfo processInfo] environment];
        NSString *launchURL = [[environment objectForKey:@"LIGHTKIT_START_URL"] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if ([launchURL length] == 0) {
            launchURL = [[environment objectForKey:@"WEBKIT_LIGHTWEIGHT_START_URL"] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        }
        if ([launchURL length] == 0) {
            launchURL = [[environment objectForKey:@"WEBKIT_LEGACY_IOS_START_URL"] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        }
        NSURL *URL = [NSURL URLWithString:launchURL];
        if (!isLaunchableURL(URL)) {
            [self restoreSession];
        } else {
            BrowserTab *tab = [[BrowserTab alloc] initWithEngine:_engine URL:URL];
            [_tabs addObject:tab];
            [tab release];
            _usesLaunchURLOverride = YES;
            _selectedTabIndex = 0;
        }
        if ([_tabs count] == 0) {
            BrowserTab *tab = [[BrowserTab alloc] initWithEngine:_engine URL:defaultNewTabURL()];
            [_tabs addObject:tab];
            [tab release];
            _selectedTabIndex = 0;
        }
    }
    return self;
}

- (void)restoreSession
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    id session = [defaults objectForKey:@"BrowserSession"];
    if (![session isKindOfClass:[NSDictionary class]]) {
        return;
    }
    id version = [session objectForKey:@"Version"];
    id URLs = [session objectForKey:@"URLs"];
    id selectedTab = [session objectForKey:@"SelectedTab"];
    if (![version isKindOfClass:[NSNumber class]] || [version integerValue] != 1) {
        return;
    }
    if (![URLs isKindOfClass:[NSArray class]]) {
        return;
    }
    if (![selectedTab isKindOfClass:[NSNumber class]]) {
        return;
    }
    NSInteger selected = [selectedTab integerValue];
    NSInteger restoredIndex = NSIntegerMax;
    NSUInteger i;
    for (i = 0; i < [URLs count] && [_tabs count] < 4; i++) {
        id string = [URLs objectAtIndex:i];
        if (![string isKindOfClass:[NSString class]]) {
            continue;
        }
        NSURL *URL = [NSURL URLWithString:string];
        if (isRestorableURL(URL)) {
            BrowserTab *tab = [[BrowserTab alloc] initWithEngine:_engine URL:URL];
            [_tabs addObject:tab];
            [tab release];
            if (selected >= 0 && (NSInteger)i == selected) {
                restoredIndex = (NSInteger)[_tabs count] - 1;
            }
        }
    }
    if (restoredIndex == NSIntegerMax) {
        _selectedTabIndex = 0;
    } else {
        _selectedTabIndex = (unsigned int)restoredIndex;
    }
}

- (void)persistSession
{
    if (_usesLaunchURLOverride) {
        return;
    }
    NSMutableArray *URLs = [NSMutableArray arrayWithCapacity:[_tabs count]];
    NSUInteger selected = 0;
    NSUInteger i;
    for (i = 0; i < [_tabs count]; i++) {
        NSURL *URL = [[_tabs objectAtIndex:i] lastCommittedURL];
        if (isRestorableURL(URL)) {
            if (i == _selectedTabIndex) {
                selected = [URLs count];
            }
            [URLs addObject:[URL absoluteString]];
        }
    }
    NSDictionary *session = [NSDictionary dictionaryWithObjectsAndKeys:
                             [NSNumber numberWithInteger:1], @"Version",
                             URLs, @"URLs",
                             [NSNumber numberWithUnsignedInteger:selected], @"SelectedTab", nil];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if (![[defaults objectForKey:@"BrowserSession"] isEqual:session]) {
        [defaults setObject:session forKey:@"BrowserSession"];
    }
}

- (NSArray *)tabs
{
    return _tabs;
}

- (NSUInteger)selectedTabIndex
{
    return _selectedTabIndex;
}

- (void)loadView
{
    CGRect screenFrame = [[UIScreen mainScreen] applicationFrame];
    UIView *root = [[UIView alloc] initWithFrame:screenFrame];
    [root setAutoresizingMask:UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight];
    [root setBackgroundColor:[UIColor scrollViewTexturedBackgroundColor]];

    float width = CGRectGetWidth([root bounds]);
    float height = CGRectGetHeight([root bounds]);

    _statusBarBackdrop = [[UIView alloc] initWithFrame:CGRectZero];
    [_statusBarBackdrop setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [_statusBarBackdrop setBackgroundColor:LWKChromeGrayColor()];
    [root addSubview:_statusBarBackdrop];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(0.0f, 0.0f, width, 22.0f)];
    [_titleLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [_titleLabel setBackgroundColor:LWKChromeGrayColor()];
    [_titleLabel setFont:[UIFont boldSystemFontOfSize:13.0f]];
    [_titleLabel setTextAlignment:UITextAlignmentCenter];
    [_titleLabel setTextColor:[UIColor blackColor]];
    [_titleLabel setLineBreakMode:UILineBreakModeTailTruncation];
    [root addSubview:_titleLabel];

    _addressBar = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 22.0f, width, 42.0f)];
    [_addressBar setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [_addressBar setBackgroundColor:[UIColor colorWithWhite:0.91f alpha:1.0f]];

    float addressFieldX = 76.0f;
    float addressFieldWidth = ((width - 76.0f) - 4.0f) - 38.0f - 4.0f;
    CGRect addressFieldFrame = CGRectMake(addressFieldX, 5.0f, addressFieldWidth, 32.0f);

    _backButton = [[UIButton buttonWithType:UIButtonTypeRoundedRect] retain];
    [_backButton setFrame:CGRectMake(4.0f, 5.0f, 32.0f, 32.0f)];
    [_backButton setTitle:@"\u2039" forState:UIControlStateNormal];
    [[_backButton titleLabel] setFont:[UIFont boldSystemFontOfSize:24.0f]];
    [_backButton addTarget:self action:@selector(goBack:) forControlEvents:UIControlEventTouchUpInside];
    [_addressBar addSubview:_backButton];

    _forwardButton = [[UIButton buttonWithType:UIButtonTypeRoundedRect] retain];
    [_forwardButton setFrame:CGRectMake(40.0f, 5.0f, 32.0f, 32.0f)];
    [_forwardButton setTitle:@"\u203a" forState:UIControlStateNormal];
    [[_forwardButton titleLabel] setFont:[UIFont boldSystemFontOfSize:24.0f]];
    [_forwardButton addTarget:self action:@selector(goForward:) forControlEvents:UIControlEventTouchUpInside];
    [_addressBar addSubview:_forwardButton];

    BOOL isIOS7 = LWKIsIOS7OrLater();
    if (!isIOS7) {
        LWKProgressView *progress = [[LWKProgressView alloc] initWithFrame:addressFieldFrame];
        _progressView = progress;
        [_progressView setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
        [_addressBar addSubview:_progressView];
    }

    _addressField = [[UITextField alloc] initWithFrame:addressFieldFrame];
    [_addressField setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    if (isIOS7) {
        [_addressField setBorderStyle:UITextBorderStyleRoundedRect];
    } else {
        [_addressField setBorderStyle:UITextBorderStyleNone];
        [_addressField setBackgroundColor:[UIColor clearColor]];
    }
    [_addressField setClearButtonMode:UITextFieldViewModeWhileEditing];
    [_addressField setAutocapitalizationType:UITextAutocapitalizationTypeNone];
    [_addressField setAutocorrectionType:UITextAutocorrectionTypeNo];
    if (!isIOS7) {
        [_addressField setFont:[UIFont systemFontOfSize:15.0f]];
        if ([_addressField respondsToSelector:@selector(setPaddingTop:)]) {
            float paddingTop = 6.0f;
            if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
                paddingTop = 5.0f;
            }
            [_addressField setPaddingTop:paddingTop];
            [_addressField setPaddingLeft:8.0f];
            [_addressField setPaddingRight:8.0f];
        }
        [_addressField setTextColor:[UIColor colorWithRed:0.4f green:0.4f blue:0.4f alpha:1.0f]];
    }
    [_addressField setKeyboardType:UIKeyboardTypeDefault];
    [_addressField setReturnKeyType:UIReturnKeyGo];
    [_addressField setDelegate:self];
    [_addressBar addSubview:_addressField];

    _downloadIndicatorButton = [[UIButton buttonWithType:UIButtonTypeCustom] retain];
    float addressFieldMaxX = CGRectGetMaxX(addressFieldFrame);
    [_downloadIndicatorButton setFrame:CGRectMake(addressFieldMaxX - 24.0f - 6.0f, 4.0f, 24.0f, 24.0f)];
    [_downloadIndicatorButton setAutoresizingMask:UIViewAutoresizingFlexibleLeftMargin];
    [_downloadIndicatorButton setTitle:@"\u2b07" forState:UIControlStateNormal];
    [[_downloadIndicatorButton titleLabel] setFont:[UIFont boldSystemFontOfSize:15.0f]];
    [_downloadIndicatorButton setTitleColor:[UIColor colorWithRed:0.15f green:0.47f blue:0.87f alpha:1.0f]
                                   forState:UIControlStateNormal];
    [_downloadIndicatorButton addTarget:self action:@selector(showLibraryDownloads:) forControlEvents:UIControlEventTouchUpInside];
    [_downloadIndicatorButton setHidden:YES];
    [_addressBar addSubview:_downloadIndicatorButton];

    _goButton = [[UIButton buttonWithType:UIButtonTypeRoundedRect] retain];
    [_goButton setFrame:CGRectMake(width - 4.0f - 38.0f, 5.0f, 38.0f, 32.0f)];
    [_goButton setAutoresizingMask:UIViewAutoresizingFlexibleLeftMargin];
    [_goButton setTitle:@"Go" forState:UIControlStateNormal];
    [_goButton addTarget:self action:@selector(loadAddress:) forControlEvents:UIControlEventTouchUpInside];
    [_addressBar addSubview:_goButton];

    [root addSubview:_addressBar];

    float contentTop = 64.0f;
    if (isIOS7) {
        UIProgressView *progress = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        _progressView = progress;
        [_progressView setFrame:CGRectMake(0.0f, contentTop, width, 3.0f)];
        [_progressView setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
        if ([_progressView respondsToSelector:@selector(setTrackTintColor:)]) {
            [_progressView performSelector:@selector(setTrackTintColor:) withObject:LWKChromeGrayColor()];
        }
        [root addSubview:_progressView];
        contentTop += 3.0f;
    }

    float webViewHeight = (height - contentTop) - 44.0f;
    if (webViewHeight < 0.0f) {
        webViewHeight = 0.0f;
    }
    _webViewContainer = [[UIView alloc] initWithFrame:CGRectMake(0.0f, contentTop, width, webViewHeight)];
    [_webViewContainer setAutoresizingMask:UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight];
    [_webViewContainer setBackgroundColor:[UIColor scrollViewTexturedBackgroundColor]];
    [root addSubview:_webViewContainer];

    _toolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0.0f, height - 44.0f, width, 44.0f)];
    [_toolbar setAutoresizingMask:UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleWidth];

    _reloadItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh
                                                               target:self
                                                               action:@selector(reload:)];
    UIBarButtonItem *spacer = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace
                                                                             target:self
                                                                             action:nil];
    _libraryItem = [[UIBarButtonItem alloc] initWithTitle:@"Library"
                                                   style:UIBarButtonItemStyleBordered
                                                  target:self
                                                  action:@selector(showLibrary:)];
    _tabsItem = [[UIBarButtonItem alloc] initWithTitle:@"Tabs (1)"
                                                style:UIBarButtonItemStyleBordered
                                               target:self
                                               action:@selector(showTabs:)];
    _settingsItem = [[UIBarButtonItem alloc] initWithTitle:@"Settings"
                                                    style:UIBarButtonItemStyleBordered
                                                   target:self
                                                   action:@selector(showSettings:)];
    [_toolbar setItems:[NSArray arrayWithObjects:_reloadItem, spacer, _libraryItem, _tabsItem, _settingsItem, nil]];
    [spacer release];
    [root addSubview:_toolbar];

    [self setView:root];
    [root release];

    [self refreshBrowserChrome];
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];
    [self layoutChromeForCurrentSafeArea];
}

- (void)layoutChromeForCurrentSafeArea
{
    UIView *view = [self view];
    UIEdgeInsets insets = UIEdgeInsetsZero;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunguarded-availability-new"
    if ([view respondsToSelector:@selector(safeAreaInsets)]) {
        insets = [view safeAreaInsets];
    }
#pragma clang diagnostic pop
    float width = CGRectGetWidth([view bounds]);
    float height = CGRectGetHeight([view bounds]);

    float top = insets.top;
    if (top <= 0.0f && LWKIsIOS7OrLater()) {
        top += CGRectGetHeight([[UIApplication sharedApplication] statusBarFrame]);
    }

    [_statusBarBackdrop setFrame:CGRectMake(0.0f, 0.0f, width, top)];
    [_titleLabel setFrame:CGRectMake(0.0f, top, width, 22.0f)];
    [_addressBar setFrame:CGRectMake(0.0f, top + 22.0f, width, 42.0f)];

    float contentTop = top + 22.0f + 42.0f;
    if (_progressView != nil && ![_progressView isKindOfClass:[LWKProgressView class]]) {
        [_progressView setFrame:CGRectMake(0.0f, contentTop, width, 3.0f)];
        contentTop += 3.0f;
    }

    float toolbarY = (height - insets.bottom) - 44.0f;
    [_toolbar setFrame:CGRectMake(0.0f, toolbarY, width, 44.0f)];
    float webViewHeight = toolbarY - contentTop;
    if (webViewHeight < 0.0f) {
        webViewHeight = 0.0f;
    }
    [_webViewContainer setFrame:CGRectMake(0.0f, contentTop, width, webViewHeight)];
}

- (void)viewDidAppear:(BOOL)animated
{
    [super viewDidAppear:animated];
    _viewHasAppeared = YES;
    if (!_pageActivationScheduled) {
        _pageActivationScheduled = YES;
        [self performSelector:@selector(activateSelectedTabAfterPresentation) withObject:nil afterDelay:0.0];
    }

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if (!_tabCycleProbeScheduled &&
        ([defaults boolForKey:@"LIGHTKIT_TAB_CYCLE_PROBE"] ||
         [defaults boolForKey:@"WEBKIT_LIGHTWEIGHT_TAB_CYCLE_PROBE"] ||
         [defaults boolForKey:@"WEBKIT_LEGACY_IOS_TAB_CYCLE_PROBE"])) {
        _tabCycleProbeScheduled = YES;
        if ([_tabs count] < 3) {
            if ([LIBDiagnostics isCategoryEnabled:0x10]) {
                LIBDiagnosticLogInternal(0x10, @"tab-cycle-probe-skip", @"reason=insufficient-tabs tabCount=%lu", (unsigned long)[_tabs count]);
            }
        } else {
            if ([LIBDiagnostics isCategoryEnabled:0x10]) {
                LIBDiagnosticLogInternal(0x10, @"tab-cycle-probe-schedule", @"tabCount=%lu initialIndex=%lu steps=2@25,1@55,2@85,1@115", (unsigned long)[_tabs count], (unsigned long)_selectedTabIndex);
            }
            [self performSelector:@selector(runTabCycleProbeStep:) withObject:[NSNumber numberWithUnsignedInteger:2] afterDelay:25.0];
            [self performSelector:@selector(runTabCycleProbeStep:) withObject:[NSNumber numberWithUnsignedInteger:1] afterDelay:55.0];
            [self performSelector:@selector(runTabCycleProbeStep:) withObject:[NSNumber numberWithUnsignedInteger:2] afterDelay:85.0];
            [self performSelector:@selector(runTabCycleProbeStep:) withObject:[NSNumber numberWithUnsignedInteger:1] afterDelay:115.0];
        }
    }
}

- (void)activateSelectedTabAfterPresentation
{
    _pageActivationScheduled = NO;
    if (_viewHasAppeared) {
        [self activateSelectedTabAndLoadIfNeeded:YES];
    }
}

- (void)runTabCycleProbeStep:(id)step
{
    NSUInteger index = [step unsignedIntegerValue];
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogInternal(0x10, @"tab-cycle-probe-step", @"fromIndex=%lu toIndex=%lu tabCount=%lu", (unsigned long)_selectedTabIndex, (unsigned long)index, (unsigned long)[_tabs count]);
    }
    [self selectTabAtIndex:(unsigned int)index];
}

- (void)viewDidUnload
{
    [super viewDidUnload];
    _viewHasAppeared = NO;
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(activateSelectedTabAfterPresentation)
                                               object:nil];
    _pageActivationScheduled = NO;
    [self releaseViewReferences];
}

- (void)releaseViewReferences
{
    [_addressField setDelegate:nil];
    [_statusBarBackdrop release];
    _statusBarBackdrop = nil;
    [_titleLabel release];
    _titleLabel = nil;
    [_addressBar release];
    _addressBar = nil;
    [_backButton release];
    _backButton = nil;
    [_forwardButton release];
    _forwardButton = nil;
    [_addressField release];
    _addressField = nil;
    [_goButton release];
    _goButton = nil;
    [_progressView release];
    _progressView = nil;
    [_downloadIndicatorButton release];
    _downloadIndicatorButton = nil;
    [_webViewContainer release];
    _webViewContainer = nil;
    [_toolbar release];
    _toolbar = nil;
    [_reloadItem release];
    _reloadItem = nil;
    [_libraryItem release];
    _libraryItem = nil;
    [_tabsItem release];
    _tabsItem = nil;
    [_settingsItem release];
    _settingsItem = nil;
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(NSInteger)orientation{
    return [[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad ||
           orientation != UIInterfaceOrientationPortraitUpsideDown;
}

- (id)currentTab
{
    if (_selectedTabIndex < [_tabs count]) {
        return [_tabs objectAtIndex:_selectedTabIndex];
    }
    return nil;
}

- (id)tabForPage:(id)page
{
    NSUInteger i;
    for (i = 0; i < [_tabs count]; i++) {
        id tab = [_tabs objectAtIndex:i];
        if ([tab page] == page) {
            return tab;
        }
    }
    return nil;
}

- (void)activateSelectedTabAndLoadIfNeeded:(BOOL)loadIfNeeded
{
    BrowserTab *tab = [self currentTab];
    if (tab == nil || _webViewContainer == nil) {
        return;
    }

    BOOL discardInactive = shouldDiscardInactiveTabHosts();
    unsigned long long physicalMemory = [LWKDeviceProfile effectiveMemoryBytes];
    if ([LIBDiagnostics isCategoryEnabled:0x10]) {
        LIBDiagnosticLogBoundedInternal(0x10, @"inactive-tab-policy", 1, @"physicalMemory=%llu discardInactive=%d", physicalMemory, (int)discardInactive);
    }

    BOOL unloadedAny = NO;
    NSUInteger i;
    for (i = 0; i < [_tabs count]; i++) {
        if (i == _selectedTabIndex) {
            continue;
        }
        BrowserTab *other = [_tabs objectAtIndex:i];
        if (!discardInactive) {
            [[other page] setActive:NO];
        } else if ([other page] != nil) {
            [other unloadPage];
            unloadedAny = YES;
        }
    }
    if (unloadedAny) {
        [_engine releaseMemoryAfterDiscardingPages];
    }

    NSArray *subviews = [[_webViewContainer subviews] copy];
    for (UIView *subview in subviews) {
        [subview removeFromSuperview];
    }
    [subviews release];

    id<LWKPage> page = [tab ensurePageWithFrame:[_webViewContainer bounds] delegate:self];
    [_webViewContainer addSubview:[page nativeView]];
    [page setActive:YES];

    if (loadIfNeeded) {
        NSString *startPageHTML = nil;
        if (LWKIsStartPageURL([tab URL])) {
            startPageHTML = [LWKStartPageBuilder HTMLString];
        }
        NSError *error = nil;
        if (![tab loadIfNeededWithStartPageHTMLString:startPageHTML error:&error]) {
            [self showError:error];
        }
    }
    [self refreshBrowserChrome];
}

- (void)addTab
{
    if ([_tabs count] < [BrowserViewController maximumTabCount]) {
        BrowserTab *tab = [[BrowserTab alloc] initWithEngine:_engine URL:defaultNewTabURL()];
        [_tabs addObject:tab];
        [tab release];
        _selectedTabIndex = (unsigned int)[_tabs count] - 1;
        [self activateSelectedTabAndLoadIfNeeded:_viewHasAppeared];
        [self persistSession];
    }
}

- (void)selectTabAtIndex:(NSUInteger)index{
    if (index < [_tabs count]) {
        _selectedTabIndex = index;
        [self activateSelectedTabAndLoadIfNeeded:_viewHasAppeared];
        [self persistSession];
    }
}

- (void)closeTabAtIndex:(NSUInteger)index{
    if (index >= [_tabs count]) {
        return;
    }
    BrowserTab *tab = [_tabs objectAtIndex:index];
    [[tab page] setDelegate:nil];
    [[[tab page] nativeView] removeFromSuperview];
    [_tabs removeObjectAtIndex:index];

    if ([_tabs count] == 0) {
        BrowserTab *replacement = [[BrowserTab alloc] initWithEngine:_engine URL:defaultNewTabURL()];
        [_tabs addObject:replacement];
        [replacement release];
        _selectedTabIndex = 0;
    } else if (index < _selectedTabIndex) {
        _selectedTabIndex--;
    } else if (_selectedTabIndex >= [_tabs count]) {
        _selectedTabIndex = (unsigned int)[_tabs count] - 1;
    }
    [self activateSelectedTabAndLoadIfNeeded:_viewHasAppeared];
    [self persistSession];
}

- (id)currentURL
{
    BrowserTab *tab = [self currentTab];
    NSURL *URL = [[tab page] currentURL];
    if (URL == nil) {
        URL = [tab URL];
    }
    return URL;
}

- (id)previewDataForPage:(id)page
{
    UIView *nativeView = [page nativeView];
    if (nativeView == nil) {
        return nil;
    }
    CGSize size = [nativeView bounds].size;
    if (size.width <= 0.0f || size.height <= 0.0f) {
        return nil;
    }

    UIGraphicsBeginImageContext(CGSizeMake(240.0f, 135.0f));
    CGContextRef context = UIGraphicsGetCurrentContext();
    if (context == NULL) {
        UIGraphicsEndImageContext();
        return nil;
    }
    CGContextSetFillColorWithColor(context, [[UIColor whiteColor] CGColor]);
    CGContextFillRect(context, CGRectMake(0.0f, 0.0f, 240.0f, 135.0f));

    float scale = MAX(240.0f / size.width, 135.0f / size.height);
    CGSize scaled = CGSizeMake(size.width * scale, size.height * scale);
    CGContextSaveGState(context);
    CGContextTranslateCTM(context, floorf((240.0f - scaled.width) * 0.5f), floorf((135.0f - scaled.height) * 0.5f));
    CGContextScaleCTM(context, scale, scale);
    [[nativeView layer] renderInContext:context];
    CGContextRestoreGState(context);

    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    NSData *data = image != nil ? UIImageJPEGRepresentation(image, 0.62f) : nil;
    UIGraphicsEndImageContext();
    return data;
}

- (void)bookmarkCurrentPage
{
    BrowserTab *tab = [self currentTab];
    id page = [tab page];
    NSURL *URL = [self currentURL];
    NSString *title = [page title];
    if ([title length] == 0 || [title isEqualToString:@"Untitled"]) {
        title = [tab title];
    }
    if ([title length] == 0 || [title isEqualToString:@"New Tab"]) {
        title = [URL host];
    }
    [[LWKBrowserDataStore sharedStore] addBookmarkForURL:URL
                                                   title:title
                                             previewData:[self previewDataForPage:page]];
}

- (void)capturePreviewForBookmarkURL:(id)URL
{
    LWKBrowserDataStore *store = [LWKBrowserDataStore sharedStore];
    if (![store hasBookmarkForURL:URL]) {
        return;
    }
    BrowserTab *tab = [self currentTab];
    id page = [tab page];
    NSURL *currentURL = [page currentURL];
    if (page == nil) {
        return;
    }
    if (![[currentURL absoluteString] isEqualToString:[URL absoluteString]]) {
        return;
    }
    NSString *title = [page title];
    if ([title length] == 0 || [title isEqualToString:@"Untitled"]) {
        title = [tab title];
    }
    [store updateBookmarkForURL:URL title:title previewData:[self previewDataForPage:page]];
}

- (void)bookmarksChanged:(id)notification
{
    if (!_viewHasAppeared) {
        return;
    }
    if (!LWKIsStartPageURL([self currentURL])) {
        return;
    }
    [[self currentTab] prepareToLoadURL:[NSURL URLWithString:LWKStartPageURLString]];
    [self activateSelectedTabAndLoadIfNeeded:YES];
}

- (id)URLFromAddressField
{
    NSString *text = [[_addressField text] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([text length] == 0) {
        return nil;
    }
    return [LWKURLResolver URLFromUserInput:text];
}

- (void)loadAddress:(id)sender
{
    [_addressField resignFirstResponder];
    [self loadURLInCurrentTab:[self URLFromAddressField]];
}

- (BOOL)loadURLInCurrentTab:(id)URL
{
    if (URL == nil) {
        return NO;
    }
    BrowserTab *tab = [self currentTab];
    if (tab == nil) {
        return NO;
    }
    [tab prepareToLoadURL:URL];
    if (_webViewContainer != nil) {
        [self activateSelectedTabAndLoadIfNeeded:_viewHasAppeared];
    }
    [self persistSession];
    return YES;
}

- (void)reload:(id)sender
{
    BrowserTab *tab = [self currentTab];
    if (!LWKIsStartPageURL([self currentURL])) {
        NSError *error = nil;
        if (![[tab page] reloadWithError:&error]) {
            [self showError:error];
        }
    } else {
        [tab prepareToLoadURL:[NSURL URLWithString:LWKStartPageURLString]];
        [self activateSelectedTabAndLoadIfNeeded:YES];
    }
}

- (void)goBack:(id)sender
{
    NSError *error = nil;
    if (![[[self currentTab] page] goBackWithError:&error]) {
        [self showError:error];
    }
}

- (void)goForward:(id)sender
{
    NSError *error = nil;
    if (![[[self currentTab] page] goForwardWithError:&error]) {
        [self showError:error];
    }
}

- (BOOL)textFieldShouldReturn:(id)textField
{
    if (textField == _addressField) {
        [self loadAddress:textField];
    }
    return YES;
}

- (void)textFieldDidBeginEditing:(id)textField
{
    if (textField != _addressField) {
        return;
    }
    if (![_progressView respondsToSelector:@selector(setEditing:)]) {
        return;
    }
    [(id)_progressView setEditing:YES];
    [_addressField setTextColor:[UIColor blackColor]];
}

- (void)textFieldDidEndEditing:(id)textField
{
    if (textField != _addressField) {
        return;
    }
    if (![_progressView respondsToSelector:@selector(setEditing:)]) {
        return;
    }
    [(id)_progressView setEditing:NO];
    [_addressField setTextColor:[UIColor colorWithRed:0.4f green:0.4f blue:0.4f alpha:1.0f]];
}

- (void)downloadsChanged:(id)notification
{
    BOOL active = NO;
    for (LWKDownloadItem *item in [[LWKDownloadManager sharedManager] downloads]) {
        if ([item state] == 1 || [item state] == 0) {
            active = YES;
            break;
        }
    }
    [_downloadIndicatorButton setHidden:!active];
}

- (void)showLibraryDownloads:(id)sender
{
    [self showLibrary:nil];
    [_libraryViewController selectDownloadsMode];
}

- (void)shareDownloadedFile:(id)download
{
    NSString *path = [download destinationPath];
    if ([path length] == 0) {
        return;
    }
    if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
        return;
    }
    [_pendingShareURL release];
    _pendingShareURL = [[NSURL fileURLWithPath:path] retain];

    BOOL hadAuxiliaryController = _presentedAuxiliaryViewController != nil;
    [self dismissAuxiliaryController];
    if (!hadAuxiliaryController) {
        [self presentPendingShare];
    } else {
        [self performSelector:@selector(presentPendingShare) withObject:nil afterDelay:0.3];
    }
}

- (void)presentPendingShare
{
    if (_pendingShareURL == nil) {
        return;
    }
    [self dismissDocumentInteractionController];
    _documentInteractionController = [[UIDocumentInteractionController interactionControllerWithURL:_pendingShareURL] retain];
    [_documentInteractionController setDelegate:self];
    if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
        [_documentInteractionController presentOptionsMenuFromBarButtonItem:_libraryItem animated:YES];
    } else {
        CGRect rect = _toolbar != nil ? [_toolbar bounds] : CGRectZero;
        [_documentInteractionController presentOptionsMenuFromRect:rect inView:_toolbar animated:YES];
    }
    [_pendingShareURL release];
    _pendingShareURL = nil;
}

- (void)dismissDocumentInteractionController
{
    [_documentInteractionController dismissMenuAnimated:NO];
    [_documentInteractionController setDelegate:nil];
    [_documentInteractionController release];
    _documentInteractionController = nil;
}

- (id)documentInteractionControllerViewControllerForPreview:(id)controller
{
    return self;
}

- (void)showTabs:(id)sender
{
    if (_tabListViewController == nil) {
        _tabListViewController = [[TabListViewController alloc] init];
        [_tabListViewController setBrowserViewController:self];
    }
    [self presentAuxiliaryController:_tabListViewController fromBarButtonItem:_tabsItem];
}

- (void)showLibrary:(id)sender
{
    if (_libraryViewController == nil) {
        _libraryViewController = [[LibraryViewController alloc] init];
        [_libraryViewController setBrowserViewController:self];
    }
    [self presentAuxiliaryController:_libraryViewController fromBarButtonItem:_libraryItem];
}

- (void)loadURLFromLibrary:(id)URL
{
    if (URL != nil) {
        [self dismissAuxiliaryController];
        [self loadURLInCurrentTab:URL];
    }
}

- (BOOL)openBrowserURL:(id)URL
{
    if (!isLaunchableURL(URL)) {
        return NO;
    }
    BrowserTab *tab = [self currentTab];
    if (tab == nil) {
        return NO;
    }
    NSString *current = [[[tab URL] absoluteString] lowercaseString];
    NSString *requested = [[URL absoluteString] lowercaseString];
    if ([current isEqualToString:requested]) {
        return YES;
    }
    _usesLaunchURLOverride = YES;
    return [self loadURLInCurrentTab:URL];
}

- (BOOL)writeAutomationResult:(id)result identifier:(id)identifier
{
    NSString *directory = LWKAutomationDirectory();
    if ([directory length] == 0) {
        return NO;
    }
    NSError *error = nil;
    if (![[NSFileManager defaultManager] createDirectoryAtPath:directory
                                    withIntermediateDirectories:YES
                                                     attributes:nil
                                                          error:&error]) {
        return NO;
    }
    NSString *filename = [identifier stringByAppendingPathExtension:@"plist"];
    NSString *path = [directory stringByAppendingPathComponent:filename];
    return [result writeToFile:path atomically:YES];
}

- (BOOL)handleAutomationURL:(id)URL
{
    NSDictionary *arguments = LWKAutomationArgumentsFromURL(URL);
    NSString *identifier = [arguments objectForKey:@"id"];
    NSString *command = [[arguments objectForKey:@"command"] lowercaseString];
    if (!LWKAutomationIdentifierIsValid(identifier) || [command length] == 0 || [command length] > 32) {
        return NO;
    }

    double startTime = CACurrentMediaTime();
    [self view];
    if ([[self currentTab] page] == nil) {
        [self activateSelectedTabAndLoadIfNeeded:YES];
    }

    BOOL succeeded = NO;
    NSString *message = @"Unsupported automation command";
    NSMutableDictionary *details = [NSMutableDictionary dictionary];
    id<LWKPage> page = [[self currentTab] page];
    id<LWKPageAutomation> automation = nil;
    if ([page conformsToProtocol:@protocol(LWKPageAutomation)]) {
        automation = (id<LWKPageAutomation>)page;
    }

    if ([command isEqualToString:@"open"]) {
        NSString *urlString = [arguments objectForKey:@"url"];
        NSURL *targetURL = [urlString length] < 0x2001 ? [NSURL URLWithString:urlString] : nil;
        if ([urlString length] == 0 || targetURL == nil || !isLaunchableURL(targetURL)) {
            message = @"Open requires an absolute HTTP or HTTPS URL";
        } else {
            succeeded = [self openBrowserURL:targetURL];
            message = succeeded ? @"Navigation accepted" : @"Navigation was rejected";
        }
    } else if ([command isEqualToString:@"tap"]) {
        float x = 0.0f;
        float y = 0.0f;
        if (automation == nil) {
            message = @"The current engine does not support page automation";
        } else if (LWKAutomationParseCoordinate([arguments objectForKey:@"x"], &x) &&
                   LWKAutomationParseCoordinate([arguments objectForKey:@"y"], &y)) {
            CGPoint point = CGPointMake(x, y);
            succeeded = [automation automationTapAtViewportPoint:point];
            message = succeeded ? @"Tap dispatched" : @"Tap was outside the active page viewport";
        } else {
            message = @"Tap requires finite x and y coordinates";
        }
    } else if ([command isEqualToString:@"tap-element"]) {
        NSString *selector = [arguments objectForKey:@"selector"];
        NSInteger index = [[arguments objectForKey:@"index"] integerValue];
        if (automation == nil) {
            message = @"The current engine does not support page automation";
        } else if ([selector length] == 0 || [selector length] > 0x400 || index < 0 || index > 0x1000) {
            message = @"Element tap requires a CSS selector and an index from 0 through 4096";
        } else {
            NSDictionary *element = [automation automationViewportElementMatchingSelector:selector
                                                                                   atIndex:(unsigned int)index];
            if (element != nil) {
                [details addEntriesFromDictionary:element];
            }
            id viewportX = [element objectForKey:@"ElementViewportX"];
            id viewportY = [element objectForKey:@"ElementViewportY"];
            if (![[element objectForKey:@"ElementFound"] boolValue]) {
                NSString *reason = [element objectForKey:@"ElementFailureReason"];
                message = reason != nil ? reason : @"The element could not be located";
            } else {
                CGPoint point = CGPointMake((float)[viewportX doubleValue], (float)[viewportY doubleValue]);
                succeeded = [automation automationTapAtViewportPoint:point];
                message = succeeded ? @"Matching element tap dispatched" : @"The matching element was outside the active page viewport";
            }
        }
    } else if ([command isEqualToString:@"scroll"]) {
        float x = 0.0f;
        float y = 0.0f;
        BOOL animated = [[arguments objectForKey:@"animated"] boolValue];
        if (automation == nil) {
            message = @"The current engine does not support page automation";
        } else if (LWKAutomationParseCoordinate([arguments objectForKey:@"x"], &x) &&
                   LWKAutomationParseCoordinate([arguments objectForKey:@"y"], &y)) {
            CGPoint point = CGPointMake(x, y);
            succeeded = [automation automationScrollToDocumentPoint:point animated:animated];
            message = succeeded ? @"Scroll dispatched" : @"Scroll was rejected";
        } else {
            message = @"Scroll requires finite x and y coordinates";
        }
    } else if ([command isEqualToString:@"text"]) {
        NSString *text = [arguments objectForKey:@"value"];
        NSString *target = [arguments objectForKey:@"target"];
        if ([target length] == 0) {
            target = @"current";
        }
        NSString *lowerTarget = [target lowercaseString];
        BOOL replace = [[arguments objectForKey:@"replace"] boolValue];
        if ([text length] == 0 || [text length] > 0x2000) {
            message = @"Text must contain between 1 and 8192 characters";
        } else if ([lowerTarget isEqualToString:@"page"]) {
            BOOL inserted = NO;
            if (automation != nil) {
                inserted = [automation automationInsertText:text];
            }
            succeeded = inserted;
            message = succeeded ? @"Text dispatched to the focused page editor" : @"No editable page element is focused";
        } else {
            id responder = nil;
            if ([lowerTarget isEqualToString:@"address"]) {
                [_addressField becomeFirstResponder];
                if (replace) {
                    [_addressField setText:@""];
                }
                responder = _addressField;
            } else if ([lowerTarget isEqualToString:@"current"]) {
                [self view];
                responder = LWKAutomationFirstResponderInView([self view]);
            }
            if ([responder conformsToProtocol:@protocol(UIKeyInput)]) {
                [responder insertText:text];
                succeeded = YES;
            }
            message = succeeded ? @"Text dispatched to the current UIKit input" : @"No compatible text input is focused";
        }
        [details setObject:[NSNumber numberWithUnsignedInteger:[text length]] forKey:@"TextLength"];
    } else if ([command isEqualToString:@"capture"]) {
        id captureMethod = nil;
        NSData *data = LWKAutomationScreenPNGData([[self view] window], &captureMethod);
        NSString *directory = LWKAutomationDirectory();
        NSString *filename = [identifier stringByAppendingPathExtension:@"png"];
        NSString *path = [directory stringByAppendingPathComponent:filename];
        NSError *error = nil;
        BOOL directoryReady = NO;
        if ([directory length] != 0) {
            directoryReady = [[NSFileManager defaultManager] createDirectoryAtPath:directory
                                                       withIntermediateDirectories:YES
                                                                        attributes:nil
                                                                             error:&error];
        }
        BOOL written = NO;
        if (directoryReady && [data length] != 0) {
            written = [data writeToFile:path atomically:YES];
        }
        succeeded = written;
        message = succeeded ? @"Screen capture written" : @"Screen capture failed";
        if (succeeded) {
            [details setObject:[@"LightKitAutomation" stringByAppendingPathComponent:filename] forKey:@"Artifact"];
            [details setObject:captureMethod forKey:@"CaptureMethod"];
            [details setObject:[NSNumber numberWithUnsignedInteger:[data length]] forKey:@"ArtifactBytes"];
        }
    } else if ([command isEqualToString:@"state"]) {
        NSMutableDictionary *state = [NSMutableDictionary dictionary];
        if (automation != nil) {
            [state addEntriesFromDictionary:[automation automationState]];
        }
        NSString *currentURL = [[self currentURL] absoluteString];
        if (currentURL != nil) {
            [state setObject:currentURL forKey:@"CurrentURL"];
        }
        NSString *title = [page title];
        if ([title length] != 0) {
            [state setObject:title forKey:@"Title"];
        }
        [state setObject:[NSNumber numberWithInteger:[[UIApplication sharedApplication] applicationState]]
                  forKey:@"ApplicationState"];
        [state setObject:[NSNumber numberWithInt:getpid()] forKey:@"ProcessIdentifier"];
        [state setObject:[NSNumber numberWithUnsignedLongLong:LWKRuntimeResidentMemoryBytes()]
                  forKey:@"ResidentMemoryBytes"];
        [state setObject:[LIBDiagnostics categoryStringFromMask:[LIBDiagnostics enabledMask]]
                  forKey:@"DiagnosticsEnabled"];
        [state setObject:[LIBDiagnostics categoryStringFromMask:[LIBDiagnostics savedMaskForNextLaunch]]
                  forKey:@"DiagnosticsSavedForNextLaunch"];
        [details setObject:state forKey:@"State"];
        succeeded = automation != nil;
        message = succeeded ? @"State captured" : @"The current engine does not expose automation state";
    } else if ([command isEqualToString:@"flush"]) {
        [LIBDiagnostics flushPersistentLog];
        succeeded = YES;
        message = @"Persistent diagnostics flushed";
    }

    NSMutableDictionary *result = [NSMutableDictionary dictionaryWithObjectsAndKeys:
                                   [NSNumber numberWithInteger:1], @"Version",
                                   identifier, @"Identifier",
                                   command, @"Command",
                                   [NSNumber numberWithBool:succeeded], @"Success",
                                   message, @"Message",
                                   [NSNumber numberWithDouble:[[NSDate date] timeIntervalSince1970]], @"Timestamp",
                                   nil];
    [result addEntriesFromDictionary:details];

    double duration = CACurrentMediaTime() - startTime;
    if (duration <= 0.0) {
        duration = 0.0;
    }
    unsigned long long durationMicroseconds = (unsigned long long)(duration * 1000000.0);
    if ([LIBDiagnostics isCategoryEnabled:0x20]) {
        LIBDiagnosticLogBoundedInternal(0x20, @"automation-command", 0x100, @"command=%@ success=%d durationUs=%llu identifierLength=%lu", command, (int)succeeded, durationMicroseconds, (unsigned long)[identifier length]);
    }
    return [self writeAutomationResult:result identifier:identifier];
}

- (void)showSettings:(id)sender
{
    if (_settingsViewController == nil) {
        _settingsViewController = [[SettingsViewController alloc] init];
        [_settingsViewController setBrowserViewController:self];
    }
    [self presentAuxiliaryController:_settingsViewController fromBarButtonItem:_settingsItem];
}

- (void)presentAuxiliaryController:(id)controller fromBarButtonItem:(id)barButtonItem
{
    if (_presentedAuxiliaryViewController == controller) {
        [self dismissAuxiliaryController];
        return;
    }
    [self dismissAuxiliaryController];

    UINavigationController *navigationController = [[UINavigationController alloc] initWithRootViewController:controller];
    UIBarButtonItem *doneItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                              target:self
                                                                              action:@selector(dismissAuxiliaryController)];
    [[controller navigationItem] setRightBarButtonItem:doneItem];
    [doneItem release];
    _presentedAuxiliaryViewController = controller;

    if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
        _browserPopoverController = [[UIPopoverController alloc] initWithContentViewController:navigationController];
        [_browserPopoverController setDelegate:self];
        [_browserPopoverController presentPopoverFromBarButtonItem:barButtonItem
                                         permittedArrowDirections:UIPopoverArrowDirectionAny
                                                         animated:YES];
    } else {
        [navigationController setModalPresentationStyle:UIModalPresentationFullScreen];
        if ([self respondsToSelector:@selector(presentViewController:animated:completion:)]) {
            [self presentViewController:navigationController animated:YES completion:nil];
        } else {
            [self presentModalViewController:navigationController animated:YES];
        }
    }
    [navigationController release];
}

- (void)dismissAuxiliaryController
{
    _presentedAuxiliaryViewController = nil;
    if (_browserPopoverController == nil) {
        if ([self respondsToSelector:@selector(presentedViewController)]) {
            if ([self presentedViewController] != nil) {
                [self dismissViewControllerAnimated:YES completion:nil];
            }
        } else if ([self modalViewController] != nil) {
            [self dismissModalViewControllerAnimated:YES];
        }
    } else {
        [_browserPopoverController dismissPopoverAnimated:YES];
        [_browserPopoverController setDelegate:nil];
        [_browserPopoverController release];
        _browserPopoverController = nil;
    }
}

- (void)popoverControllerDidDismissPopover:(id)popoverController
{
    if (popoverController != _browserPopoverController) {
        return;
    }
    _presentedAuxiliaryViewController = nil;
    [_browserPopoverController setDelegate:nil];
    [_browserPopoverController release];
    _browserPopoverController = nil;
}

- (void)refreshBrowserChrome
{
    BrowserTab *tab = [self currentTab];
    id page = [tab page];
    NSString *title = [tab title];
    if ([title length] == 0) {
        title = @"Untitled";
    }
    [_titleLabel setText:title];

    NSURL *URL = [page currentURL];
    if (URL == nil) {
        URL = [tab URL];
    }
    if (![_addressField isFirstResponder]) {
        [_addressField setText:[URL absoluteString]];
    }

    float progress = [tab isLoading] ? [tab estimatedProgress] : 0.0f;
    [(id)_progressView setProgress:progress];
    [_backButton setEnabled:[page canGoBack]];
    [_forwardButton setEnabled:[page canGoForward]];
    [_reloadItem setEnabled:page != nil && [page isEngineAvailable]];
    [_tabsItem setTitle:[NSString stringWithFormat:@"Tabs (%u)", (unsigned int)[_tabs count]]];
}

- (void)showError:(id)error
{
    if (error != nil) {
        [_titleLabel setText:[NSString stringWithFormat:@"Load failed: %@", [error localizedDescription]]];
        [(id)_progressView setProgress:0.0f];
    }
}

- (void)page:(id)page didStartLoadingURL:(id)URL
{
    BrowserTab *tab = [self tabForPage:page];
    [tab setURL:URL];
    [tab setLoading:YES];
    [tab setEstimatedProgress:0.05f];
    if (tab == [self currentTab]) {
        [self refreshBrowserChrome];
    }
}

- (void)page:(id)page didFinishLoadingURL:(id)URL
{
    BrowserTab *tab = [self tabForPage:page];
    [tab setURL:URL];
    [tab setLastCommittedURL:URL];
    if ([[tab title] isEqualToString:@"New Tab"]) {
        NSString *name = [URL lastPathComponent];
        if ([name length] == 0) {
            name = [URL host];
        }
        if ([name length] != 0) {
            [tab setTitle:name];
        }
    }
    [tab setLoading:NO];
    [tab setEstimatedProgress:1.0f];

    LWKBrowserDataStore *store = [LWKBrowserDataStore sharedStore];
    [store recordVisitToURL:URL title:[tab title]];
    if (tab == [self currentTab] && [store hasBookmarkForURL:URL]) {
        [self performSelector:@selector(capturePreviewForBookmarkURL:) withObject:URL afterDelay:2.0];
    }
    if (tab == [self currentTab]) {
        [self refreshBrowserChrome];
    }
    [[_tabListViewController tableView] reloadData];
    [self persistSession];
}

- (void)page:(id)page didFailLoadingURL:(id)URL error:(id)error
{
    BrowserTab *tab = [self tabForPage:page];
    if (URL != nil) {
        [tab setURL:URL];
    }
    [tab setLoading:NO];
    [tab setEstimatedProgress:0.0f];
    if (tab == [self currentTab]) {
        [self showError:error];
    }
}

- (void)page:(id)page didChangeTitle:(id)title
{
    BrowserTab *tab = [self tabForPage:page];
    if ([title length] != 0) {
        [tab setTitle:title];
    }
    NSURL *URL = [page currentURL];
    LWKBrowserDataStore *store = [LWKBrowserDataStore sharedStore];
    if ([store hasBookmarkForURL:URL]) {
        [store updateBookmarkForURL:URL title:title previewData:nil];
    }
    if (tab == [self currentTab]) {
        [self refreshBrowserChrome];
    }
    [[_tabListViewController tableView] reloadData];
}

- (void)page:(id)page didUpdateEstimatedProgress:(float)progress
{
    BrowserTab *tab = [self tabForPage:page];
    [tab setEstimatedProgress:progress];
    if (tab == [self currentTab]) {
        [(id)_progressView setProgress:[tab isLoading] ? progress : 0.0f];
    }
}

- (void)page:(id)page didRequestDownloadURL:(id)URL suggestedFilename:(id)filename
{
    LWKDownloadItem *download = [[LWKDownloadManager sharedManager] startDownloadFromURL:URL
                                                                       suggestedFilename:filename];
    if (download != nil) {
        [_titleLabel setText:[NSString stringWithFormat:@"Downloading %@", [download filename]]];
    }
}

- (void)page:(id)page didRequestNewTabForURL:(id)URL
{
    if (URL != nil && [_tabs count] < [BrowserViewController maximumTabCount]) {
        BrowserTab *tab = [[BrowserTab alloc] initWithEngine:_engine URL:URL];
        [_tabs addObject:tab];
        [tab release];
        _selectedTabIndex = (unsigned int)[_tabs count] - 1;
        [self activateSelectedTabAndLoadIfNeeded:_viewHasAppeared];
        [self persistSession];
    }
}

- (void)pageDidChangeNavigationState:(id)page
{
    BrowserTab *tab = [self tabForPage:page];
    NSURL *URL = [page currentURL];
    if (URL != nil) {
        [tab setURL:URL];
        [tab setLastCommittedURL:URL];
    }
    if (tab == [self currentTab]) {
        [self refreshBrowserChrome];
    }
    [self persistSession];
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    NSUInteger i;
    for (i = 0; i < [_tabs count]; i++) {
        if (i != _selectedTabIndex) {
            [[_tabs objectAtIndex:i] unloadPage];
        }
    }
    [[_tabListViewController tableView] reloadData];
}

- (void)dealloc
{
    [NSObject cancelPreviousPerformRequestsWithTarget:self];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self dismissDocumentInteractionController];
    [_pendingShareURL release];
    [_browserPopoverController setDelegate:nil];
    [_browserPopoverController release];

    [_tabListViewController setBrowserViewController:nil];
    [_tabListViewController release];
    [_libraryViewController setBrowserViewController:nil];
    [_libraryViewController release];
    [_settingsViewController setBrowserViewController:nil];
    [_settingsViewController release];

    for (BrowserTab *tab in _tabs) {
        [[tab page] setDelegate:nil];
    }
    [_tabs release];
    [_engine release];
    [self releaseViewReferences];
    [super dealloc];
}

@end

BOOL LWKIsIOS7OrLater(void)
{
    static dispatch_once_t onceToken;
    static BOOL isIOS7OrLater;
    dispatch_once(&onceToken, ^{
        isIOS7OrLater = [[[UIDevice currentDevice] systemVersion] compare:@"7.0" options:NSNumericSearch] != NSOrderedAscending;
    });
    return isIOS7OrLater;
}

UIColor *LWKChromeGrayColor(void)
{
    return [UIColor colorWithWhite:0.86f alpha:1.0f];
}

BOOL isRestorableURL(NSURL *URL)
{
    if ([[URL absoluteString] length] == 0) {
        return NO;
    }
    if (LWKIsStartPageURL(URL)) {
        return YES;
    }
    NSString *scheme = [[URL scheme] lowercaseString];
    if (![scheme isEqualToString:@"http"] && ![scheme isEqualToString:@"https"]) {
        return NO;
    }
    return [[URL host] length] != 0;
}

BOOL isLaunchableURL(NSURL *URL)
{
    return LWKIsSmokeTestURL(URL) || isRestorableURL(URL);
}

NSURL *defaultNewTabURL(void)
{
    NSURL *URL = [NSURL URLWithString:[[SettingsViewController class] defaultNewTabURLString]];
    if (!isRestorableURL(URL)) {
        URL = [NSURL URLWithString:LWKStartPageURLString];
    }
    return URL;
}

BOOL shouldDiscardInactiveTabHosts(void)
{
    return [LWKDeviceProfile isConstrainedDevice];
}

NSString *LWKAutomationDirectory(void)
{
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    if ([paths count] == 0) {
        return nil;
    }
    return [[paths objectAtIndex:0] stringByAppendingPathComponent:@"LightKitAutomation"];
}

NSString *LWKAutomationDecodedQueryComponent(CFStringRef string)
{
    if (string == NULL) {
        return nil;
    }
    CFStringRef decoded = CFURLCreateStringByReplacingPercentEscapesUsingEncoding(kCFAllocatorDefault, string, CFSTR(""), kCFStringEncodingUTF8);
    return [(NSString *)decoded autorelease];
}

NSDictionary *LWKAutomationArgumentsFromURL(NSURL *URL)
{
    if (![[[URL scheme] lowercaseString] isEqualToString:@"lightkit"]) {
        return nil;
    }
    if (![[[URL host] lowercaseString] isEqualToString:@"automation"]) {
        return nil;
    }
    NSMutableDictionary *arguments = [NSMutableDictionary dictionary];
    NSArray *components = [[URL query] componentsSeparatedByString:@"&"];
    for (NSString *component in components) {
        NSRange equals = [component rangeOfString:@"="];
        if (equals.location == NSNotFound) {
            return nil;
        }
        NSString *key = LWKAutomationDecodedQueryComponent((CFStringRef)[component substringToIndex:equals.location]);
        NSString *value = LWKAutomationDecodedQueryComponent((CFStringRef)[component substringFromIndex:equals.location + 1]);
        if ([key length] == 0 || value == nil || [arguments objectForKey:key] != nil) {
            return nil;
        }
        [arguments setObject:value forKey:key];
    }
    return arguments;
}

BOOL LWKAutomationIdentifierIsValid(NSString *identifier)
{
    NSUInteger length = [identifier length];
    if (length == 0 || length > 0x40) {
        return NO;
    }
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-"];
    return [identifier rangeOfCharacterFromSet:[allowed invertedSet]].location == NSNotFound;
}

BOOL LWKAutomationParseCoordinate(NSString *string, float *outValue)
{
    if ([string length] == 0) {
        return NO;
    }
    NSScanner *scanner = [NSScanner scannerWithString:string];
    double value = 0.0;
    if (![scanner scanDouble:&value] || ![scanner isAtEnd]) {
        return NO;
    }
    if (fabs(value) == INFINITY) {
        return NO;
    }
    *outValue = (float)value;
    return YES;
}

UIView *LWKAutomationFirstResponderInView(UIView *view)
{
    if ([view isFirstResponder]) {
        return view;
    }
    for (UIView *subview in [view subviews]) {
        UIView *responder = LWKAutomationFirstResponderInView(subview);
        if (responder != nil) {
            return responder;
        }
    }
    return nil;
}

NSData *LWKAutomationScreenPNGData(UIView *view, id *captureMethod)
{
    typedef CGImageRef (*LWKUIGetScreenImageFunction)(void);
    LWKUIGetScreenImageFunction getScreenImage = (LWKUIGetScreenImageFunction)dlsym(RTLD_DEFAULT, "UIGetScreenImage");
    if (getScreenImage != NULL) {
        CGImageRef screenImage = getScreenImage();
        if (screenImage != NULL) {
            UIImage *image = [UIImage imageWithCGImage:screenImage];
            NSData *data = UIImagePNGRepresentation(image);
            if ([data length] != 0) {
                if (captureMethod != NULL) {
                    *captureMethod = @"system-compositor";
                }
                return data;
            }
        }
    }

    if (view == nil) {
        return nil;
    }
    CGFloat scale = 1.0f;
    UIScreen *screen = [UIScreen mainScreen];
    if ([screen respondsToSelector:@selector(scale)]) {
        scale = [screen scale];
    }
    CGRect bounds = [view bounds];
    UIGraphicsBeginImageContextWithOptions(bounds.size, YES, scale);
    CGContextRef context = UIGraphicsGetCurrentContext();
    UIImage *image = nil;
    if (context != NULL) {
        [[view layer] renderInContext:context];
        image = UIGraphicsGetImageFromCurrentImageContext();
    }
    NSData *data = image != nil ? UIImagePNGRepresentation(image) : nil;
    UIGraphicsEndImageContext();
    if ([data length] != 0 && captureMethod != NULL) {
        *captureMethod = @"window-layer-fallback";
    }
    return data;
}

