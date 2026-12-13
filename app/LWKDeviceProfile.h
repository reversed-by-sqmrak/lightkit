// LWKDeviceProfile.
#import "LWKCommon.h"

@interface LWKDeviceProfile : NSObject
+ (id)availableProfiles;
+ (id)savedProfile;
+ (void)setSavedProfile:(id)arg1;
+ (void)configureEnvironmentFromDefaults;
+ (unsigned long long)effectiveMemoryBytes;
+ (BOOL)isConstrainedDevice;
@end
