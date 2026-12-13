// LegacyIOSDOMHTMLFrameElement, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMHTMLFRAMEELEMENT_H
#define LEGACY_IOS_LEGACYIOSDOMHTMLFRAMEELEMENT_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMHTMLElement.h"

@interface LegacyIOSDOMHTMLFrameElement : LegacyIOSDOMHTMLElement

@property (nonatomic, readonly, assign) LegacyIOSWebFrame * contentFrame;
@property (copy) NSString * frameBorder;
@property (copy) NSString * longDesc;
@property (copy) NSString * marginHeight;
@property (copy) NSString * marginWidth;
@property (copy) NSString * name;
@property (assign) BOOL noResize;
@property (copy) NSString * scrolling;
@property (copy) NSString * src;
@property (readonly, assign) LegacyIOSDOMDocument * contentDocument;
@property (readonly, assign) LegacyIOSDOMAbstractView * contentWindow;
@property (copy) NSString * location;
@property (readonly, assign) int width;
@property (readonly, assign) int height;

- (int)structuralComplexityContribution;
@end

#endif
