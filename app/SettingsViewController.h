// SettingsViewController.
#import "LWKCommon.h"

@interface SettingsViewController : UIViewController <UITextFieldDelegate>
{
    BrowserViewController * _browserViewController;
    UIScrollView * _scrollView;
    UILabel * _defaultURLLabel;
    UIButton * _useCurrentPageButton;
    UITextField * _searchTemplateField;
    UILabel * _searchTemplateStatusLabel;
    UISegmentedControl * _deviceProfileControl;
    UILabel * _diagnosticsValueLabel;
    NSMutableArray * _diagnosticSwitches;
}
@property (nonatomic, assign) BrowserViewController * browserViewController;
+ (id)defaultNewTabURLString;
+ (void)setDefaultNewTabURLString:(id)arg1;
+ (void)resetDefaultNewTabURLString;
- (id)init;
- (void)loadView;
- (void)viewWillAppear:(BOOL)arg1;
- (void)viewDidUnload;
- (void)updateControls;
- (void)deviceProfileChanged:(id)arg1;
- (void)diagnosticSwitchChanged:(id)arg1;
- (BOOL)textFieldShouldReturn:(id)arg1;
- (void)saveSearchTemplate:(id)arg1;
- (void)resetSearchTemplate:(id)arg1;
- (void)useCurrentPage:(id)arg1;
- (void)resetDefaultURL:(id)arg1;
- (void)dealloc;
@end
