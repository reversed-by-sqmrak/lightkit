// TabListViewController.
#import "TabListViewController.h"
#import "LWKPageDelegate.h"
#import "BrowserViewController.h"
#import "BrowserTab.h"

@implementation TabListViewController

- (id)init
{
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        [self setTitle:@"Tabs"];
        [self setContentSizeForViewInPopover:CGSizeMake(420.0f, 320.0f)];
    }
    return self;
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    [[self tableView] reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(id)tableView{
    return 2;
}

- (NSInteger)tableView:(id)tableView numberOfRowsInSection:(NSInteger)section{
    if (section == 0) {
        return (int)[[_browserViewController tabs] count];
    }
    return 1;
}

- (id)tableView:(id)tableView titleForHeaderInSection:(NSInteger)section{
    if (section == 0) {
        return @"Open Tabs";
    }
    return nil;
}

- (id)tableView:(id)tableView cellForRowAtIndexPath:(id)indexPath
{
    BOOL isTabSection = [indexPath section] == 0;
    NSString *identifier = isTabSection ? @"TabCell" : @"NewTabCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (cell == nil) {
        cell = [[[UITableViewCell alloc] initWithStyle:(isTabSection ? UITableViewCellStyleSubtitle : UITableViewCellStyleDefault)
                                       reuseIdentifier:identifier] autorelease];
    }
    if (isTabSection) {
        BrowserTab *tab = [[_browserViewController tabs] objectAtIndex:[indexPath row]];
        NSString *title = [tab title];
        if ([title length] == 0) {
            title = @"Untitled";
        }
        [[cell textLabel] setText:title];

        NSString *detail = [[tab URL] absoluteString];
        if ([detail length] == 0) {
            detail = @"New Tab";
        }
        if ([tab isUnloaded]) {
            detail = [detail stringByAppendingString:@" — unloaded"];
        }
        [[cell detailTextLabel] setText:detail];
        [cell setAccessoryType:([indexPath row] == (int)[_browserViewController selectedTabIndex]) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone];
        [cell setSelectionStyle:UITableViewCellSelectionStyleBlue];
    } else {
        BOOL canAdd = [[_browserViewController tabs] count] < [BrowserViewController maximumTabCount];
        [[cell textLabel] setText:canAdd ? @"New Tab" : @"Four-tab limit reached"];
        [[cell textLabel] setTextColor:(canAdd ? [UIColor blackColor] : [UIColor grayColor])];
        [cell setSelectionStyle:canAdd ? UITableViewCellSelectionStyleBlue : UITableViewCellSelectionStyleNone];
        [cell setAccessoryType:canAdd ? UITableViewCellAccessoryDisclosureIndicator : UITableViewCellAccessoryNone];
    }
    return cell;
}

- (BOOL)tableView:(id)tableView canEditRowAtIndexPath:(id)indexPath
{
    return [indexPath section] == 0;
}

- (void)tableView:(id)tableView commitEditingStyle:(NSInteger)editingStyle forRowAtIndexPath:(id)indexPath{
    if (editingStyle == UITableViewCellEditingStyleDelete && [indexPath section] == 0) {
        [_browserViewController closeTabAtIndex:[indexPath row]];
        [[self tableView] reloadData];
    }
}

- (void)tableView:(id)tableView didSelectRowAtIndexPath:(id)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if ([indexPath section] == 1) {
        if ([[_browserViewController tabs] count] >= [BrowserViewController maximumTabCount]) {
            return;
        }
        [_browserViewController addTab];
    } else {
        [_browserViewController selectTabAtIndex:[indexPath row]];
    }
    [_browserViewController dismissAuxiliaryController];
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
