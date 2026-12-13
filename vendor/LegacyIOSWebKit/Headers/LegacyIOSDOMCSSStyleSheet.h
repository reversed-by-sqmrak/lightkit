// LegacyIOSDOMCSSStyleSheet, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSDOMCSSSTYLESHEET_H
#define LEGACY_IOS_LEGACYIOSDOMCSSSTYLESHEET_H

#import "LegacyIOSWebKitTypes.h"
#import "LegacyIOSDOMStyleSheet.h"

@interface LegacyIOSDOMCSSStyleSheet : LegacyIOSDOMStyleSheet

@property (readonly, assign) LegacyIOSDOMCSSRule * ownerRule;
@property (readonly, assign) LegacyIOSDOMCSSRuleList * cssRules;
@property (readonly, assign) LegacyIOSDOMCSSRuleList * rules;

- (unsigned int)insertRule:(id)arg1 :(unsigned int)arg2;
- (unsigned int)insertRule:(id)arg1 index:(unsigned int)arg2;
- (void)deleteRule:(unsigned int)arg1;
- (int)addRule:(id)arg1 style:(id)arg2 index:(unsigned int)arg3;
- (void)removeRule:(unsigned int)arg1;
@end

#endif
