// LWKPage protocol.
#import "LWKCommon.h"

@protocol LWKPage <NSObject>
@property (nonatomic, assign) id<LWKPageDelegate> delegate;
@property (nonatomic, retain, readonly) id nativeView;
@property (nonatomic, readonly, getter=isEngineAvailable) BOOL engineAvailable;
@property (nonatomic, copy, readonly) NSString * unavailableReason;
@property (nonatomic, retain, readonly) NSURL * currentURL;
@property (nonatomic, copy, readonly) NSString * title;
@property (nonatomic, readonly) float estimatedProgress;
@property (nonatomic, readonly) BOOL canGoBack;
@property (nonatomic, readonly) BOOL canGoForward;
- (void)discardForMemoryPressure;
- (BOOL)loadURL:(id)arg1 error:(id *)arg2;
- (BOOL)loadStartPageHTMLString:(id)arg1 error:(id *)arg2;
- (BOOL)loadBundledStartPageWithError:(id *)arg1;
- (BOOL)loadBundledSmokeTestWithError:(id *)arg1;
- (BOOL)reloadWithError:(id *)arg1;
- (BOOL)goBackWithError:(id *)arg1;
- (BOOL)goForwardWithError:(id *)arg1;
- (void)setActive:(BOOL)arg1;
extern NSString *const LWKPageErrorDomain;

// error codes carried by LWKPageErrorDomain
enum {
    LWKPageErrorEngineUnavailable = 1,
    LWKPageErrorUnsupportedScheme = 2,
    LWKPageErrorLoadFailed = 4,
};
@end
