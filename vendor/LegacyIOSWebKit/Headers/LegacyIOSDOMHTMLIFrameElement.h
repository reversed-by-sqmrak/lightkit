// LegacyIOSDOMHTMLIFrameElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLIFRAMEELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLIFRAMEELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLIFrameElement : LegacyIOSDOMHTMLElement

@property (nonatomic, readonly, assign) LegacyIOSWebFrame * contentFrame;
@property (copy) NSString * align;
@property (copy) NSString * frameBorder;
@property (copy) NSString * height;
@property (copy) NSString * longDesc;
@property (copy) NSString * marginHeight;
@property (copy) NSString * marginWidth;
@property (copy) NSString * name;
@property (copy) NSString * scrolling;
@property (copy) NSString * src;
@property (copy) NSString * width;
@property (readonly, assign) LegacyIOSDOMDocument * contentDocument;
@property (readonly, assign) LegacyIOSDOMAbstractView * contentWindow;

- (int)structuralComplexityContribution;
- (id)sandbox;
- (void)setSandbox:(id)arg1;
- (id)srcdoc;
- (void)setSrcdoc:(id)arg1;
@end

#endif
