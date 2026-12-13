// LegacyIOSWebElementDictionary, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBELEMENTDICTIONARY_H
#define LEGACY_IOS_LEGACYIOSWEBELEMENTDICTIONARY_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebElementDictionary : NSDictionary

- (id)initWithHitTestResult:(void *)arg1;
- (void)dealloc;
- (void)_fillCache;
- (unsigned int)count;
- (id)keyEnumerator;
- (id)objectForKey:(id)arg1;
- (id)_domNode;
- (id)_webFrame;
- (id)_altDisplayString;
- (id)_spellingToolTip;
- (id)_absoluteImageURL;
- (id)_absoluteMediaURL;
- (id)_isSelected;
- (id)_title;
- (id)_absoluteLinkURL;
- (id)_targetWebFrame;
- (id)_titleDisplayString;
- (id)_textContent;
- (id)_isLiveLink;
- (id)_isContentEditable;
- (id)_isInScrollBar;

+ (void)initialize;
+ (void)initializeLookupTable;
@end

#endif
