// LWKProgressView.
#import "LWKProgressView.h"
#import <QuartzCore/QuartzCore.h>

@implementation LWKProgressView

- (id)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _progressImageView = [[UIImageView alloc] init];
        [[_progressImageView layer] setAnchorPoint:CGPointZero];
        [self addSubview:_progressImageView];

        _backgroundImageView = [[UIImageView alloc] init];
        [_backgroundImageView setTransform:CGAffineTransformMakeScale(-1.0f, 1.0f)];
        [[_backgroundImageView layer] setAnchorPoint:CGPointZero];
        [self addSubview:_backgroundImageView];

        [self setClipsToBounds:YES];
    }
    return self;
}

- (void)dealloc
{
    [_progressImageView release];
    [_backgroundImageView release];
    [super dealloc];
}

- (void)setProgress:(float)progress
{
    if (_progress != progress) {
        _progress = progress;
        [self setNeedsLayout];
    }
}

- (void)setEditing:(BOOL)editing
{
    if (_editing != editing) {
        _editing = editing;
        [self setNeedsLayout];
    }
}

- (void)updateImageViewGeometry:(id)imageView forProgress:(float)progress
{
    CGRect bounds = [self bounds];
    [imageView setBounds:CGRectMake(0.0f, 0.0f, bounds.size.width * progress, bounds.size.height)];
    if (bounds.size.width > 0.0f) {
        UIImage *image = (UIImage *)[imageView image];
        CGSize imageSize = [image size];
        float imageRatio = imageSize.width / bounds.size.width;
        float contentsWidth;
        if (imageRatio <= progress) {
            if (1.0f - imageRatio < progress) {
                contentsWidth = 1.0f - ((1.0f - progress) * 0.5f) / imageRatio;
            } else {
                contentsWidth = 0.5f;
            }
        } else {
            contentsWidth = (progress * 0.5f) / imageRatio;
        }
        CALayer *layer = [imageView layer];
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        [layer setContentsRect:CGRectMake(0.0f, 0.0f, contentsWidth, 1.0f)];
        float centerX = contentsWidth <= 0.5f ? 1.0f : 0.5f / contentsWidth;
        [layer setContentsCenter:CGRectMake(centerX, 0.0f, 0.0f, 1.0f)];
        [CATransaction commit];
    }
}

- (void)layoutSubviews
{
    [super layoutSubviews];

    [_progressImageView setImage:[UIImage imageNamed:@"URLProgress"]];
    [_backgroundImageView setImage:[UIImage imageNamed:@"URL"]];

    [_progressImageView setCenter:CGPointZero];
    [_backgroundImageView setCenter:CGPointMake(CGRectGetMaxX([self bounds]), 0.0f)];

    [self updateImageViewGeometry:_progressImageView forProgress:_progress];

    float visibleProgress;
    if (_editing) {
        visibleProgress = 0.0f;
    } else {
        visibleProgress = _progress;
        if (visibleProgress < 0.0f) {
            visibleProgress = 0.0f;
        }
        if (visibleProgress > 1.0f) {
            visibleProgress = 1.0f;
        }
    }
    [self updateImageViewGeometry:_backgroundImageView forProgress:1.0f - visibleProgress];
}

- (float)progress
{
    return _progress;
}

- (BOOL)isEditing
{
    return _editing;
}

@end
