// LWKDeviceProfile.
#import "LWKDeviceProfile.h"
#include <stdlib.h>

// the engine also reads the legacy webkit variable, both must carry the same value
NSString *const LWKDeviceProfileEnvironmentKey = @"LIGHTKIT_DEVICE_PROFILE";

@implementation LWKDeviceProfile

+ (id)availableProfiles
{
    return [NSArray arrayWithObjects:@"auto", @"512mb", @"1gb", nil];
}

+ (id)savedProfile
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *profile = [defaults stringForKey:@"LightKitDeviceProfile"];

    if (![[self availableProfiles] containsObject:profile]) {
        profile = [defaults stringForKey:@"LightweightDeviceProfile"];
        if ([[self availableProfiles] containsObject:profile])
            [defaults setObject:profile forKey:@"LightKitDeviceProfile"];
    }
    if (![[self availableProfiles] containsObject:profile])
        profile = @"auto";
    return profile;
}

+ (void)setSavedProfile:(id)profile
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

    if (![[self availableProfiles] containsObject:profile])
        profile = @"auto";
    [defaults setObject:profile forKey:@"LightKitDeviceProfile"];
    [defaults removeObjectForKey:@"LightweightDeviceProfile"];
    [defaults synchronize];
}

+ (void)configureEnvironmentFromDefaults
{
    NSString *profile = [self savedProfile];

    if (![profile isEqualToString:@"auto"]) {
        setenv("LIGHTKIT_DEVICE_PROFILE", [profile UTF8String], 1);
        setenv("WEBKIT_LIGHTWEIGHT_DEVICE_PROFILE", [profile UTF8String], 1);
    } else {
        unsetenv("LIGHTKIT_DEVICE_PROFILE");
        unsetenv("WEBKIT_LIGHTWEIGHT_DEVICE_PROFILE");
    }
}

+ (unsigned long long)effectiveMemoryBytes
{
    NSString *profile = [[[[NSProcessInfo processInfo] environment] objectForKey:@"LIGHTKIT_DEVICE_PROFILE"] lowercaseString];

    if ([profile length] == 0) {
        profile = [[[[NSProcessInfo processInfo] environment] objectForKey:@"WEBKIT_LIGHTWEIGHT_DEVICE_PROFILE"] lowercaseString];
    }
    if ([profile isEqualToString:@"512mb"])
        return 512ULL * 1024ULL * 1024ULL;
    if ([profile isEqualToString:@"1gb"])
        return 1024ULL * 1024ULL * 1024ULL;
    return [[NSProcessInfo processInfo] physicalMemory];
}

+ (BOOL)isConstrainedDevice
{
    unsigned long long bytes = [self effectiveMemoryBytes];

    if (bytes == 0)
        return NO;
    return bytes < 0x30000000ULL;
}

@end
