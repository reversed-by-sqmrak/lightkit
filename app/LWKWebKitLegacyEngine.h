// LWKWebKitLegacyEngine.
#import "LWKCommon.h"

@interface LWKWebKitLegacyEngine : NSObject <LWKEngine>
- (id)newPage;
- (void)releaseMemoryAfterDiscardingPages;
@end
