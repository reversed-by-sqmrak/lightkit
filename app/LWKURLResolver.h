// LWKURLResolver.
#import "LWKCommon.h"

@interface LWKURLResolver : NSObject
+ (id)HTTPURLFromExternalOpenURL:(id)arg1;
+ (id)defaultSearchURLTemplate;
+ (BOOL)isValidSearchURLTemplate:(id)arg1;
+ (id)searchURLTemplate;
+ (void)setSearchURLTemplate:(id)arg1;
+ (void)resetSearchURLTemplate;
+ (id)searchURLForQuery:(id)arg1;
+ (id)URLFromUserInput:(id)arg1;
@end
