// LWKPageDelegate protocol.
#import "LWKCommon.h"

@protocol LWKPageDelegate <NSObject>
@optional
- (void)page:(id)arg1 didStartLoadingURL:(id)arg2;
- (void)page:(id)arg1 didFinishLoadingURL:(id)arg2;
- (void)page:(id)arg1 didFailLoadingURL:(id)arg2 error:(id)arg3;
- (void)page:(id)arg1 didChangeTitle:(id)arg2;
- (void)page:(id)arg1 didUpdateEstimatedProgress:(float)arg2;
- (void)pageDidChangeNavigationState:(id)arg1;
- (void)page:(id)arg1 didRequestDownloadURL:(id)arg2 suggestedFilename:(id)arg3;
- (void)page:(id)arg1 didRequestNewTabForURL:(id)arg2;
- (NSUInteger)page:(id)arg1 discardInactivePagesForNavigationAtResidentBytes:(unsigned long long)arg2;
@end
