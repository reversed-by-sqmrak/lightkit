// LegacyIOSDOMCSSRule, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMCSSRULE_H
#define LEGACY_IOS_LEGACYIOSDOMCSSRULE_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMObject.h"

@interface LegacyIOSDOMCSSRule : LegacyIOSDOMObject

@property (readonly, assign) unsigned short type;
@property (copy) NSString * cssText;
@property (readonly, assign) LegacyIOSDOMCSSStyleSheet * parentStyleSheet;
@property (readonly, assign) LegacyIOSDOMCSSRule * parentRule;

- (void)dealloc;
@end

#endif
