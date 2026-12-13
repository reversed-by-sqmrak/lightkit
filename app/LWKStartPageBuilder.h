// LWKStartPageBuilder.
#import "LWKCommon.h"

@interface LWKStartPageBuilder : NSObject
+ (id)HTMLString;
// start page and smoke test addresses, compared case-insensitively
extern NSString *const LWKStartPageURLString;
extern NSString *const LWKSmokeTestURLString;
extern NSString *const LWKLegacySmokeTestURLString;
extern NSString *const LWKLightweightSmokeTestURLString;
BOOL LWKIsStartPageURL(NSURL *url);
BOOL LWKIsSmokeTestURL(NSURL *url);
@end
