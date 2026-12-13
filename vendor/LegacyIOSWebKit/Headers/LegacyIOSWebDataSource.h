// LegacyIOSWebDataSource, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBDATASOURCE_H
#define LEGACY_IOS_LEGACYIOSWEBDATASOURCE_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebDataSource : NSObject

@property (nonatomic, readonly, assign) NSDictionary * _quickLookContent;
@property (nonatomic, readonly, copy) NSData * data;
@property (nonatomic, readonly, assign) id<LegacyIOSWebDocumentRepresentation> representation;
@property (nonatomic, readonly, assign) LegacyIOSWebFrame * webFrame;
@property (nonatomic, readonly, assign) NSURLRequest * initialRequest;
@property (nonatomic, readonly, assign) NSMutableURLRequest * request;
@property (nonatomic, readonly, assign) NSURLResponse * response;
@property (nonatomic, readonly, copy) NSString * textEncodingName;
@property (nonatomic, readonly, assign, getter=isLoading) BOOL loading;
@property (nonatomic, readonly, copy) NSString * pageTitle;
@property (nonatomic, readonly, assign) NSURL * unreachableURL;
@property (nonatomic, readonly, assign) LegacyIOSWebArchive * webArchive;
@property (nonatomic, readonly, assign) LegacyIOSWebResource * mainResource;
@property (nonatomic, readonly, copy) NSArray * subresources;

- (void)_finishedLoading;
- (void)_receivedData:(id)arg1;
- (void)_setMainDocumentError:(id)arg1;
- (void)_revertToProvisionalState;
- (void)_replaceSelectionWithArchive:(id)arg1 selectReplacement:(BOOL)arg2;
- (id)_documentFragmentWithArchive:(id)arg1;
- (id)_documentFragmentWithImageResource:(id)arg1;
- (id)_imageElementWithImageResource:(id)arg1;
- (id)_URL;
- (id)_webView;
- (BOOL)_isDocumentHTML;
- (void)_makeRepresentation;
- (id)_initWithDocumentLoader:(void *)arg1;
- (id)_mainDocumentError;
- (void)_addSubframeArchives:(id)arg1;
- (id)_responseMIMEType;
- (void)_setDeferMainResourceDataLoad:(BOOL)arg1;
- (void)_setOverrideTextEncodingName:(id)arg1;
- (void)_setAllowToBeMemoryMapped;
- (void)setDataSourceDelegate:(id)arg1;
- (id)dataSourceDelegate;
- (void)_setRepresentation:(id)arg1;
- (id)initWithRequest:(id)arg1;
- (void)dealloc;
- (id)subresourceForURL:(id)arg1;
- (void)addSubresource:(id)arg1;

+ (id)_repTypesAllowImageTypeOmission:(BOOL)arg1;
+ (void)initialize;
+ (Class)_representationClassForMIMEType:(id)arg1 allowingPlugins:(BOOL)arg2;
@end

#endif
