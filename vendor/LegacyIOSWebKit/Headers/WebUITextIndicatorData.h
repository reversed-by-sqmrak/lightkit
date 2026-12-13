// WebUITextIndicatorData, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBUITEXTINDICATORDATA_H
#define LEGACY_IOS_WEBUITEXTINDICATORDATA_H

#import "LegacyIOSWebKitTypes.h"

@interface WebUITextIndicatorData : NSObject

@property (nonatomic, retain) UIImage * dataInteractionImage;
@property (nonatomic, assign) CGRect selectionRectInRootViewCoordinates;
@property (nonatomic, assign) CGRect textBoundingRectInRootViewCoordinates;
@property (nonatomic, retain) NSArray * textRectsInBoundingRectCoordinates;
@property (nonatomic, assign) float contentImageScaleFactor;
@property (nonatomic, retain) UIImage * contentImageWithHighlight;
@property (nonatomic, retain) UIImage * contentImage;
@property (nonatomic, retain) UIImage * contentImageWithoutSelection;
@property (nonatomic, assign) CGRect contentImageWithoutSelectionRectInRootViewCoordinates;
@property (nonatomic, retain) UIColor * estimatedBackgroundColor;
@end

#endif
