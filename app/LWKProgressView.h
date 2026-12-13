// LWKProgressView.
#import "LWKCommon.h"

@interface LWKProgressView : UIView
{
    UIImageView * _progressImageView;
    UIImageView * _backgroundImageView;
    float _progress;
    BOOL _editing;
}
@property (nonatomic) float progress;
@property (nonatomic, getter=isEditing) BOOL editing;
- (id)initWithFrame:(CGRect)arg1;
- (void)dealloc;
- (void)updateImageViewGeometry:(id)arg1 forProgress:(float)arg2;
- (void)layoutSubviews;
@end
