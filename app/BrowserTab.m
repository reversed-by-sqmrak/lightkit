// BrowserTab.
#import "BrowserTab.h"
#import "LWKEngine.h"
#import "LWKPage.h"
#import "LWKStartPageBuilder.h"

@implementation BrowserTab

- (id)initWithEngine:(id)engine URL:(id)URL
{
    self = [super init];
    if (self) {
        _engine = [engine retain];
        _URL = [URL retain];
        _lastCommittedURL = [URL retain];
        _needsLoad = YES;
        _loadsBundledSmokeTest = LWKIsSmokeTestURL(URL);
        if (_loadsBundledSmokeTest) {
            _title = [@"Repository Smoke Test" copy];
        } else if (LWKIsStartPageURL(URL)) {
            _title = [@"LightKit" copy];
        } else {
            _title = [@"New Tab" copy];
        }
    }
    return self;
}

- (id<LWKPage>)page
{
    return _page;
}

- (BOOL)isUnloaded
{
    return _page == nil;
}

- (id)ensurePageWithFrame:(CGRect)frame delegate:(id)delegate
{
    if (_page == nil) {
        _page = [_engine newPage];
    }
    UIView *nativeView = [_page nativeView];
    [nativeView setFrame:frame];
    [nativeView setAutoresizingMask:UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight];
    [_page setDelegate:delegate];
    return _page;
}

- (BOOL)loadIfNeededWithError:(id *)error
{
    return [self loadIfNeededWithStartPageHTMLString:nil error:error];
}

- (BOOL)loadIfNeededWithStartPageHTMLString:(id)htmlString error:(id *)error
{
    BOOL result;

    if (!_needsLoad) {
        return YES;
    }
    if (_page == nil) {
        if (error != NULL) {
            *error = [NSError errorWithDomain:LWKPageErrorDomain
                                         code:LWKPageErrorEngineUnavailable
                                     userInfo:[NSDictionary dictionaryWithObject:@"The tab's web view has not been created"
                                                                          forKey:NSLocalizedDescriptionKey]];
        }
        return NO;
    }
    if (LWKIsStartPageURL(_URL)) {
        if ([htmlString length] == 0) {
            result = [_page loadBundledStartPageWithError:error];
        } else {
            result = [_page loadStartPageHTMLString:htmlString error:error];
        }
    } else if (_loadsBundledSmokeTest || LWKIsSmokeTestURL(_URL)) {
        result = [_page loadBundledSmokeTestWithError:error];
    } else {
        result = [_page loadURL:_URL error:error];
    }
    if (result) {
        _needsLoad = NO;
    }
    return result;
}

- (void)prepareToLoadURL:(id)URL
{
    self.URL = URL;
    _needsLoad = YES;
    _estimatedProgress = 0.0f;
    _loading = NO;
    _loadsBundledSmokeTest = LWKIsSmokeTestURL(URL);
    if (_loadsBundledSmokeTest) {
        self.title = @"Repository Smoke Test";
    } else if (LWKIsStartPageURL(URL)) {
        self.title = @"LightKit";
    } else {
        self.title = @"New Tab";
    }
    if (LWKIsStartPageURL(URL)) {
        self.lastCommittedURL = URL;
    }
}

- (void)setURL:(NSURL *)URL
{
    if (_URL != URL) {
        [_URL release];
        _URL = [URL retain];
        if (URL != nil && !LWKIsSmokeTestURL(URL)) {
            _loadsBundledSmokeTest = NO;
        }
    }
}

- (void)unloadPage
{
    if (_page != nil) {
        if (!_needsLoad) {
            NSURL *currentURL = [_page currentURL];
            if (currentURL != nil) {
                self.URL = currentURL;
            }
        }
        [_page setDelegate:nil];
        [[_page nativeView] removeFromSuperview];
        [_page release];
        _page = nil;
        _estimatedProgress = 0.0f;
        _loading = NO;
        _needsLoad = YES;
    }
}

- (void)dealloc
{
    [_page setDelegate:nil];
    [_page release];
    [_engine release];
    [_URL release];
    [_lastCommittedURL release];
    [_title release];
    [super dealloc];
}

- (NSURL *)URL
{
    return _URL;
}

- (NSURL *)lastCommittedURL
{
    return _lastCommittedURL;
}

- (void)setLastCommittedURL:(NSURL *)URL
{
    if (_lastCommittedURL != URL) {
        [_lastCommittedURL release];
        _lastCommittedURL = [URL retain];
    }
}

- (NSString *)title
{
    return _title;
}

- (void)setTitle:(NSString *)title
{
    if (_title != title) {
        [_title release];
        _title = [title copy];
    }
}

- (float)estimatedProgress
{
    return _estimatedProgress;
}

- (void)setEstimatedProgress:(float)progress
{
    _estimatedProgress = progress;
}

- (BOOL)isLoading
{
    return _loading;
}

- (void)setLoading:(BOOL)loading
{
    _loading = loading;
}

@end
