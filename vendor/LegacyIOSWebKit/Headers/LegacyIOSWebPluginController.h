// LegacyIOSWebPluginController, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBPLUGINCONTROLLER_H
#define LEGACY_IOS_LEGACYIOSWEBPLUGINCONTROLLER_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWebPluginManualLoader.h"
#import "LegacyIOSWebPluginContainerCheckController.h"

@interface LegacyIOSWebPluginController : NSObject <LegacyIOSWebPluginManualLoader, LegacyIOSWebPluginContainerCheckController>

- (id)plugInViewWithArguments:(id)arg1 fromPluginPackage:(id)arg2;
- (id)initWithDocumentView:(id)arg1;
- (void)setDataSource:(id)arg1;
- (void)dealloc;
- (BOOL)plugInsAreRunning;
- (id)superlayerForPluginView:(id)arg1;
- (void)stopOnePlugin:(id)arg1;
- (void)stopOnePluginForPageCache:(id)arg1;
- (void)destroyOnePlugin:(id)arg1;
- (void)startAllPlugins;
- (void)stopAllPlugins;
- (void)stopPluginsForPageCache;
- (void)restorePluginsFromCache;
- (void)addPlugin:(id)arg1;
- (void)destroyPlugin:(id)arg1;
- (void)_webPluginContainerCancelCheckIfAllowedToLoadRequest:(id)arg1;
- (void)_cancelOutstandingChecks;
- (void)destroyAllPlugins;
- (BOOL)processingUserGesture;
- (id)_webPluginContainerCheckIfAllowedToLoadRequest:(id)arg1 inFrame:(id)arg2 resultObject:(id)arg3 selector:(SEL)arg4;
- (void)webPlugInContainerLoadRequest:(id)arg1 inFrame:(id)arg2;
- (void)webPlugInContainerWillShowFullScreenForView:(id)arg1;
- (void)webPlugInContainerDidHideFullScreenForView:(id)arg1;
- (void)webPlugInContainerShowStatus:(id)arg1;
- (void)showStatus:(id)arg1;
- (id)webFrame;
- (id)webView;
- (id)URLPolicyCheckReferrer;
- (void)pluginView:(id)arg1 receivedResponse:(id)arg2;
- (void)pluginView:(id)arg1 receivedData:(id)arg2;
- (void)pluginView:(id)arg1 receivedError:(id)arg2;
- (void)pluginViewFinishedLoading:(id)arg1;

+ (void)addPlugInView:(id)arg1;
+ (BOOL)isPlugInView:(id)arg1;
@end

#endif
