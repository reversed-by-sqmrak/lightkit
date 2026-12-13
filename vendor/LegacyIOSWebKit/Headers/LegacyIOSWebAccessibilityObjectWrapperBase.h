// LegacyIOSWebAccessibilityObjectWrapperBase, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBACCESSIBILITYOBJECTWRAPPERBASE_H
#define LEGACY_IOS_LEGACYIOSWEBACCESSIBILITYOBJECTWRAPPERBASE_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebAccessibilityObjectWrapperBase : NSObject

- (id)initWithAccessibilityObject:(void *)arg1;
- (void)attachAXObject:(void *)arg1;
- (void)detach;
- (BOOL)_prepareAccessibilityCall;
- (id)description;
- (id)debugDescription;
- (id)attachmentView;
- (void *)axBackingObject;
- (BOOL)isIsolatedObject;
- (id)baseAccessibilitySpeechHint;
- (id)baseAccessibilityHelpText;
- (CGPathRef)convertPathToScreenSpace:(void *)arg1;
- (NSRange)accessibilityVisibleCharacterRange;
- (id)_accessibilityWebDocumentView;
- (CGRect)convertRectToSpace:(struct FloatRect *)arg1 space:(int)arg2;
- (void *)baseUpdateBackingStore;
- (id)lineRectsAndText;
- (id)ariaLandmarkRoleDescription;
- (id)accessibilityPlatformMathSubscriptKey;
- (id)accessibilityPlatformMathSuperscriptKey;
- (id)accessibilityMathPostscriptPairs;
- (id)accessibilityMathPrescriptPairs;
- (id)baseAccessibilityResolvedEditingStyles;
- (void)accessibilityPostedNotification:(id)arg1;
- (void)accessibilityPostedNotification:(id)arg1 userInfo:(id)arg2;
- (id)innerHTML;
- (id)outerHTML;

+ (void)accessibilitySetShouldRepostNotifications:(BOOL)arg1;
@end

#endif
