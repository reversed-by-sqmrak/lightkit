// LegacyIOSDOMCSSMediaRule, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMCSSMEDIARULE_H
#define LEGACY_IOS_LEGACYIOSDOMCSSMEDIARULE_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMCSSRule.h"

@interface LegacyIOSDOMCSSMediaRule : LegacyIOSDOMCSSRule

@property (readonly, assign) LegacyIOSDOMMediaList * media;
@property (readonly, assign) LegacyIOSDOMCSSRuleList * cssRules;

- (unsigned int)insertRule:(id)arg1 :(unsigned int)arg2;
- (unsigned int)insertRule:(id)arg1 index:(unsigned int)arg2;
- (void)deleteRule:(unsigned int)arg1;
@end

#endif
