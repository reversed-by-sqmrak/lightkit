// LegacyIOSWebHTMLRepresentation, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBHTMLREPRESENTATION_H
#define LEGACY_IOS_LEGACYIOSWEBHTMLREPRESENTATION_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSWebDocumentRepresentation.h"
#import "LegacyIOSWebDocumentDOM.h"

@interface LegacyIOSWebHTMLRepresentation : NSObject <LegacyIOSWebDocumentRepresentation, LegacyIOSWebDocumentDOM>

- (id)init;
- (void)dealloc;
- (void)_redirectDataToManualLoader:(id)arg1 forPluginView:(id)arg2;
- (void)setDataSource:(id)arg1;
- (BOOL)_isDisplayingWebArchive;
- (void)receivedData:(id)arg1 withDataSource:(id)arg2;
- (void)receivedError:(id)arg1 withDataSource:(id)arg2;
- (void)finishedLoadingWithDataSource:(id)arg1;
- (BOOL)canProvideDocumentSource;
- (BOOL)canSaveAsWebArchive;
- (id)documentSource;
- (id)title;
- (id)LegacyIOSDOMDocument;
- (id)elementWithName:(id)arg1 inForm:(id)arg2;
- (BOOL)elementDoesAutoComplete:(id)arg1;
- (BOOL)elementIsPassword:(id)arg1;
- (id)formForElement:(id)arg1;
- (id)currentForm;
- (id)controlsInForm:(id)arg1;
- (id)searchForLabels:(id)arg1 beforeElement:(id)arg2;
- (id)searchForLabels:(id)arg1 beforeElement:(id)arg2 resultDistance:(unsigned int *)arg3 resultIsInCellAbove:(BOOL *)arg4;
- (id)matchLabels:(id)arg1 againstElement:(id)arg2;

+ (id)supportedMIMETypes;
+ (id)supportedMediaMIMETypes;
+ (id)supportedNonImageMIMETypes;
+ (id)supportedImageMIMETypes;
+ (id)unsupportedTextMIMETypes;
@end

#endif
