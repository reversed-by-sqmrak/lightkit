// BrowserTab.
#import "LWKCommon.h"

@interface BrowserTab : NSObject
{
    id<LWKEngine> _engine;
    id<LWKPage> _page;
    NSURL * _URL;
    NSURL * _lastCommittedURL;
    NSString * _title;
    float _estimatedProgress;
    BOOL _loading;
    BOOL _loadsBundledSmokeTest;
    BOOL _needsLoad;
}
@property (nonatomic, retain, readonly) id<LWKPage> page;
@property (nonatomic, retain) NSURL * URL;
@property (nonatomic, retain) NSURL * lastCommittedURL;
@property (nonatomic, copy) NSString * title;
@property (nonatomic) float estimatedProgress;
@property (nonatomic, getter=isLoading) BOOL loading;
@property (nonatomic, readonly, getter=isUnloaded) BOOL unloaded;
- (id)initWithEngine:(id)arg1 URL:(id)arg2;
- (id)ensurePageWithFrame:(CGRect)arg1 delegate:(id)arg2;
- (BOOL)loadIfNeededWithError:(id *)arg1;
- (BOOL)loadIfNeededWithStartPageHTMLString:(id)arg1 error:(id *)arg2;
- (void)prepareToLoadURL:(id)arg1;
- (void)unloadPage;
- (void)dealloc;
@end
