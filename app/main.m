// main.
#import "LWKAppDelegate.h"
#import "LWKRuntimeMetrics.h"

int main(int argc, char *argv[])
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    int result;

    LWKRuntimeMetricsStart();
    result = UIApplicationMain(argc, argv, nil, NSStringFromClass([LWKAppDelegate class]));
    [pool drain];
    return result;
}
