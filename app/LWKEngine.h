// LWKEngine protocol.
#import "LWKCommon.h"

@protocol LWKEngine <NSObject>
- (id)newPage;
- (void)releaseMemoryAfterDiscardingPages;
// creates the engine that serves the browser pages
id<LWKEngine> LWKCreateEngine(void);
@end
