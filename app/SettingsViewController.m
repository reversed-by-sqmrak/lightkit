// SettingsViewController.
#import "SettingsViewController.h"
#import "LWKPageDelegate.h"
#import "BrowserViewController.h"
#import "LIBDiagnostics.h"
#import "LWKDeviceProfile.h"
#import "LWKURLResolver.h"

// category titles and masks for the diagnostic switches
static NSString *const kLWKDiagnosticCategoryTitles[9] = {
    @"Scroll (scroll)",
    @"Font (font)",
    @"Text selection (text)",
    @"Tiles / painting (tiles)",
    @"Memory (memory)",
    @"Touch / keyboard (input)",
    @"Network (network)",
    @"JavaScript JIT (jit)",
    @"Aggregate performance (performance)",
};

static const unsigned int kLWKDiagnosticCategoryMasks[9] = {
    1, 2, 4, 8, 16, 32, 64, 128, 256,
};

@implementation SettingsViewController

+ (id)defaultNewTabURLString
{
    NSString *value = [[NSUserDefaults standardUserDefaults] stringForKey:@"DefaultNewTabURL"];
    if ([value length] == 0) {
        return @"about:lightkit";
    }
    return value;
}

+ (void)setDefaultNewTabURLString:(id)string
{
    if ([string length] != 0) {
        [[NSUserDefaults standardUserDefaults] setObject:string forKey:@"DefaultNewTabURL"];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
}

+ (void)resetDefaultNewTabURLString
{
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"DefaultNewTabURL"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (id)init
{
    self = [super init];
    if (self) {
        [self setTitle:@"Settings"];
        [self setContentSizeForViewInPopover:CGSizeMake(360.0f, 480.0f)];
    }
    return self;
}

- (void)loadView
{
    UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 460.0f)];
    [root setAutoresizingMask:UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight];
    [root setBackgroundColor:[UIColor colorWithWhite:0.94f alpha:1.0f]];

    _scrollView = [[UIScrollView alloc] initWithFrame:[root bounds]];
    [_scrollView setAutoresizingMask:UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight];
    [_scrollView setAlwaysBounceVertical:YES];
    [root addSubview:_scrollView];

    UILabel *newTabLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 16.0f, 288.0f, 24.0f)];
    [newTabLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [newTabLabel setBackgroundColor:[UIColor clearColor]];
    [newTabLabel setFont:[UIFont boldSystemFontOfSize:17.0f]];
    [newTabLabel setText:@"New-tab page"];
    [_scrollView addSubview:newTabLabel];
    [newTabLabel release];

    _defaultURLLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 43.0f, 288.0f, 48.0f)];
    [_defaultURLLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [_defaultURLLabel setBackgroundColor:[UIColor clearColor]];
    [_defaultURLLabel setFont:[UIFont systemFontOfSize:13.0f]];
    [_defaultURLLabel setTextColor:[UIColor darkGrayColor]];
    [_defaultURLLabel setNumberOfLines:2];
    [_scrollView addSubview:_defaultURLLabel];

    _useCurrentPageButton = [[UIButton buttonWithType:UIButtonTypeRoundedRect] retain];
    [_useCurrentPageButton setFrame:CGRectMake(16.0f, 97.0f, 288.0f, 38.0f)];
    [_useCurrentPageButton setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [_useCurrentPageButton setTitle:@"Use Current Page" forState:UIControlStateNormal];
    [_useCurrentPageButton addTarget:self action:@selector(useCurrentPage:) forControlEvents:UIControlEventTouchUpInside];
    [_scrollView addSubview:_useCurrentPageButton];

    UIButton *resetDefaultButton = [UIButton buttonWithType:UIButtonTypeRoundedRect];
    [resetDefaultButton setFrame:CGRectMake(16.0f, 141.0f, 288.0f, 38.0f)];
    [resetDefaultButton setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [resetDefaultButton setTitle:@"Reset to LightKit start page" forState:UIControlStateNormal];
    [resetDefaultButton addTarget:self action:@selector(resetDefaultURL:) forControlEvents:UIControlEventTouchUpInside];
    [_scrollView addSubview:resetDefaultButton];

    UILabel *searchEngineLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 197.0f, 288.0f, 24.0f)];
    [searchEngineLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [searchEngineLabel setBackgroundColor:[UIColor clearColor]];
    [searchEngineLabel setFont:[UIFont boldSystemFontOfSize:17.0f]];
    [searchEngineLabel setText:@"Search engine"];
    [_scrollView addSubview:searchEngineLabel];
    [searchEngineLabel release];

    UILabel *searchHintLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 224.0f, 288.0f, 36.0f)];
    [searchHintLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [searchHintLabel setBackgroundColor:[UIColor clearColor]];
    [searchHintLabel setFont:[UIFont systemFontOfSize:13.0f]];
    [searchHintLabel setTextColor:[UIColor darkGrayColor]];
    [searchHintLabel setNumberOfLines:2];
    [searchHintLabel setText:@"Enter an HTTP or HTTPS search URL. Use %@ where the escaped search terms belong."];
    [_scrollView addSubview:searchHintLabel];
    [searchHintLabel release];

    _searchTemplateField = [[UITextField alloc] initWithFrame:CGRectMake(16.0f, 267.0f, 288.0f, 34.0f)];
    [_searchTemplateField setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [_searchTemplateField setBorderStyle:UITextBorderStyleRoundedRect];
    [_searchTemplateField setClearButtonMode:UITextFieldViewModeWhileEditing];
    [_searchTemplateField setAutocapitalizationType:UITextAutocapitalizationTypeNone];
    [_searchTemplateField setAutocorrectionType:UITextAutocorrectionTypeNo];
    [_searchTemplateField setKeyboardType:UIKeyboardTypeURL];
    [_searchTemplateField setReturnKeyType:UIReturnKeyDone];
    [_searchTemplateField setDelegate:self];
    [_scrollView addSubview:_searchTemplateField];

    UIButton *saveButton = [UIButton buttonWithType:UIButtonTypeRoundedRect];
    [saveButton setFrame:CGRectMake(16.0f, 307.0f, 139.0f, 36.0f)];
    [saveButton setAutoresizingMask:UIViewAutoresizingFlexibleRightMargin];
    [saveButton setTitle:@"Save Search Engine" forState:UIControlStateNormal];
    [saveButton addTarget:self action:@selector(saveSearchTemplate:) forControlEvents:UIControlEventTouchUpInside];
    [_scrollView addSubview:saveButton];

    UIButton *duckDuckGoButton = [UIButton buttonWithType:UIButtonTypeRoundedRect];
    [duckDuckGoButton setFrame:CGRectMake(165.0f, 307.0f, 139.0f, 36.0f)];
    [duckDuckGoButton setAutoresizingMask:UIViewAutoresizingFlexibleLeftMargin];
    [duckDuckGoButton setTitle:@"Use DuckDuckGo" forState:UIControlStateNormal];
    [duckDuckGoButton addTarget:self action:@selector(resetSearchTemplate:) forControlEvents:UIControlEventTouchUpInside];
    [_scrollView addSubview:duckDuckGoButton];

    _searchTemplateStatusLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 348.0f, 288.0f, 34.0f)];
    [_searchTemplateStatusLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [_searchTemplateStatusLabel setBackgroundColor:[UIColor clearColor]];
    [_searchTemplateStatusLabel setFont:[UIFont systemFontOfSize:12.0f]];
    [_searchTemplateStatusLabel setTextColor:[UIColor darkGrayColor]];
    [_searchTemplateStatusLabel setNumberOfLines:2];
    [_scrollView addSubview:_searchTemplateStatusLabel];

    UILabel *deviceBudgetLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 398.0f, 288.0f, 24.0f)];
    [deviceBudgetLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [deviceBudgetLabel setBackgroundColor:[UIColor clearColor]];
    [deviceBudgetLabel setFont:[UIFont boldSystemFontOfSize:17.0f]];
    [deviceBudgetLabel setText:@"Device budget"];
    [_scrollView addSubview:deviceBudgetLabel];
    [deviceBudgetLabel release];

    _deviceProfileControl = [[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:@"Auto", @"512 MB", @"1 GB", nil]];
    [_deviceProfileControl setFrame:CGRectMake(16.0f, 429.0f, 288.0f, 32.0f)];
    [_deviceProfileControl setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [_deviceProfileControl addTarget:self action:@selector(deviceProfileChanged:) forControlEvents:UIControlEventValueChanged];
    [_scrollView addSubview:_deviceProfileControl];

    UILabel *budgetHintLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 467.0f, 288.0f, 40.0f)];
    [budgetHintLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [budgetHintLabel setBackgroundColor:[UIColor clearColor]];
    [budgetHintLabel setFont:[UIFont systemFontOfSize:13.0f]];
    [budgetHintLabel setTextColor:[UIColor darkGrayColor]];
    [budgetHintLabel setNumberOfLines:2];
    [budgetHintLabel setText:@"The budget applies after relaunch and drives engine caches, GC, tiling, and browser tab policy."];
    [_scrollView addSubview:budgetHintLabel];
    [budgetHintLabel release];

    UILabel *diagnosticsLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 527.0f, 288.0f, 24.0f)];
    [diagnosticsLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [diagnosticsLabel setBackgroundColor:[UIColor clearColor]];
    [diagnosticsLabel setFont:[UIFont boldSystemFontOfSize:17.0f]];
    [diagnosticsLabel setText:@"Runtime diagnostics"];
    [_scrollView addSubview:diagnosticsLabel];
    [diagnosticsLabel release];

    UILabel *diagnosticsHintLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 554.0f, 288.0f, 38.0f)];
    [diagnosticsHintLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [diagnosticsHintLabel setBackgroundColor:[UIColor clearColor]];
    [diagnosticsHintLabel setFont:[UIFont systemFontOfSize:13.0f]];
    [diagnosticsHintLabel setTextColor:[UIColor darkGrayColor]];
    [diagnosticsHintLabel setNumberOfLines:2];
    [diagnosticsHintLabel setText:@"Diagnostic changes apply after you quit and relaunch the browser."];
    [_scrollView addSubview:diagnosticsHintLabel];
    [diagnosticsHintLabel release];

    _diagnosticSwitches = [[NSMutableArray alloc] initWithCapacity:9];
    unsigned int i;
    for (i = 0; i < 9; i++) {
        float y = 601.0f + (float)i * 42.0f;

        UILabel *categoryLabel = [[UILabel alloc] initWithFrame:CGRectMake(24.0f, y, 184.0f, 32.0f)];
        [categoryLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
        [categoryLabel setBackgroundColor:[UIColor clearColor]];
        [categoryLabel setFont:[UIFont systemFontOfSize:15.0f]];
        [categoryLabel setText:kLWKDiagnosticCategoryTitles[i]];
        [_scrollView addSubview:categoryLabel];
        [categoryLabel release];

        UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectZero];
        [toggle sizeToFit];
        CGRect toggleFrame = [toggle frame];
        toggleFrame.origin.x = 304.0f - toggleFrame.size.width;
        toggleFrame.origin.y = y + floorf((32.0f - toggleFrame.size.height) * 0.5f);
        [toggle setFrame:toggleFrame];
        [toggle setAutoresizingMask:UIViewAutoresizingFlexibleLeftMargin];
        [toggle setTag:(int)kLWKDiagnosticCategoryMasks[i]];
        [toggle addTarget:self action:@selector(diagnosticSwitchChanged:) forControlEvents:UIControlEventValueChanged];
        [_scrollView addSubview:toggle];
        [_diagnosticSwitches addObject:toggle];
        [toggle release];
    }

    _diagnosticsValueLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 978.0f, 288.0f, 42.0f)];
    [_diagnosticsValueLabel setAutoresizingMask:UIViewAutoresizingFlexibleWidth];
    [_diagnosticsValueLabel setBackgroundColor:[UIColor clearColor]];
    [_diagnosticsValueLabel setFont:[UIFont systemFontOfSize:12.0f]];
    [_diagnosticsValueLabel setTextColor:[UIColor darkGrayColor]];
    [_diagnosticsValueLabel setNumberOfLines:2];
    [_scrollView addSubview:_diagnosticsValueLabel];

    [_scrollView setContentSize:CGSizeMake(320.0f, 1036.0f)];

    [self setView:root];
    [root release];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    [self updateControls];
}

- (void)viewDidUnload
{
    [super viewDidUnload];
    [_scrollView release];
    _scrollView = nil;
    [_defaultURLLabel release];
    _defaultURLLabel = nil;
    [_useCurrentPageButton release];
    _useCurrentPageButton = nil;
    [_searchTemplateField setDelegate:nil];
    [_searchTemplateField release];
    _searchTemplateField = nil;
    [_searchTemplateStatusLabel release];
    _searchTemplateStatusLabel = nil;
    [_deviceProfileControl release];
    _deviceProfileControl = nil;
    [_diagnosticsValueLabel release];
    _diagnosticsValueLabel = nil;
    [_diagnosticSwitches release];
    _diagnosticSwitches = nil;
}

- (void)updateControls
{
    [_defaultURLLabel setText:[NSString stringWithFormat:@"Current default: %@",
                                                         [[self class] defaultNewTabURLString]]];

    NSURL *currentURL = [_browserViewController currentURL];
    NSString *scheme = [[currentURL scheme] lowercaseString];
    BOOL webPage = [scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"];
    [_useCurrentPageButton setEnabled:webPage];

    if (![_searchTemplateField isFirstResponder]) {
        [_searchTemplateField setText:[LWKURLResolver searchURLTemplate]];
    }
    [_searchTemplateStatusLabel setTextColor:[UIColor darkGrayColor]];
    [_searchTemplateStatusLabel setText:@"Address-bar searches use this template."];

    NSArray *profiles = [LWKDeviceProfile availableProfiles];
    NSInteger selected = (NSInteger)[profiles indexOfObject:[LWKDeviceProfile savedProfile]];
    if (selected == NSNotFound) {
        selected = 0;
    }
    [_deviceProfileControl setSelectedSegmentIndex:selected];

    unsigned int mask = [LIBDiagnostics savedMaskForNextLaunch];
    NSEnumerator *enumerator = [_diagnosticSwitches objectEnumerator];
    UISwitch *toggle;
    while ((toggle = [enumerator nextObject]) != nil) {
        [toggle setOn:(mask & (unsigned int)[toggle tag]) != 0 animated:NO];
    }
    [_diagnosticsValueLabel setText:[NSString stringWithFormat:@"Next launch: %@",
                                                               [LIBDiagnostics categoryStringFromMask:mask]]];
}

- (void)deviceProfileChanged:(id)sender
{
    NSInteger selected = [sender selectedSegmentIndex];
    NSArray *profiles = [LWKDeviceProfile availableProfiles];
    if (selected >= 0 && selected < (NSInteger)[profiles count]) {
        [LWKDeviceProfile setSavedProfile:[profiles objectAtIndex:selected]];
    }
    [self updateControls];
}

- (void)diagnosticSwitchChanged:(id)sender
{
    unsigned int switchMask = (unsigned int)[sender tag];
    unsigned int mask = [LIBDiagnostics savedMaskForNextLaunch];
    if ([sender isOn]) {
        mask |= switchMask;
    } else {
        mask &= ~switchMask;
    }
    [LIBDiagnostics setSavedMaskForNextLaunch:mask];
    [self updateControls];
}

- (BOOL)textFieldShouldReturn:(id)textField
{
    if (textField == _searchTemplateField) {
        [self saveSearchTemplate:textField];
    }
    return YES;
}

- (void)saveSearchTemplate:(id)sender
{
    NSString *template = [[_searchTemplateField text] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (![LWKURLResolver isValidSearchURLTemplate:template]) {
        [_searchTemplateStatusLabel setTextColor:[UIColor colorWithRed:0.72f green:0.12f blue:0.12f alpha:1.0f]];
        [_searchTemplateStatusLabel setText:@"Invalid template. Use an HTTP(S) URL containing %@."];
    } else {
        [LWKURLResolver setSearchURLTemplate:template];
        [_searchTemplateField resignFirstResponder];
        [_searchTemplateField setText:[LWKURLResolver searchURLTemplate]];
        [_searchTemplateStatusLabel setTextColor:[UIColor colorWithRed:0.1f green:0.45f blue:0.18f alpha:1.0f]];
        [_searchTemplateStatusLabel setText:@"Search engine saved."];
    }
}

- (void)resetSearchTemplate:(id)sender
{
    [LWKURLResolver resetSearchURLTemplate];
    [_searchTemplateField resignFirstResponder];
    [_searchTemplateField setText:[LWKURLResolver searchURLTemplate]];
    [_searchTemplateStatusLabel setTextColor:[UIColor darkGrayColor]];
    [_searchTemplateStatusLabel setText:@"Using DuckDuckGo."];
}

- (void)useCurrentPage:(id)sender
{
    NSURL *currentURL = [_browserViewController currentURL];
    NSString *scheme = [[currentURL scheme] lowercaseString];
    if ([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"]) {
        [[self class] setDefaultNewTabURLString:[currentURL absoluteString]];
    }
    [self updateControls];
}

- (void)resetDefaultURL:(id)sender
{
    [[self class] resetDefaultNewTabURLString];
    [self updateControls];
}

- (void)dealloc
{
    [_scrollView release];
    [_defaultURLLabel release];
    [_useCurrentPageButton release];
    [_searchTemplateField setDelegate:nil];
    [_searchTemplateField release];
    [_searchTemplateStatusLabel release];
    [_deviceProfileControl release];
    [_diagnosticsValueLabel release];
    [_diagnosticSwitches release];
    [super dealloc];
}

- (BrowserViewController *)browserViewController
{
    return _browserViewController;
}

- (void)setBrowserViewController:(BrowserViewController *)browserViewController
{
    _browserViewController = browserViewController;
}

@end
