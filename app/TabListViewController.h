// TabListViewController.
#import "LWKCommon.h"

@interface TabListViewController : UITableViewController
{
    BrowserViewController * _browserViewController;
}
@property (nonatomic, assign) BrowserViewController * browserViewController;
- (id)init;
- (void)viewWillAppear:(BOOL)arg1;
- (NSInteger)numberOfSectionsInTableView:(id)arg1;
- (NSInteger)tableView:(id)arg1 numberOfRowsInSection:(NSInteger)arg2;
- (id)tableView:(id)arg1 titleForHeaderInSection:(NSInteger)arg2;
- (id)tableView:(id)arg1 cellForRowAtIndexPath:(id)arg2;
- (BOOL)tableView:(id)arg1 canEditRowAtIndexPath:(id)arg2;
- (void)tableView:(id)arg1 commitEditingStyle:(NSInteger)arg2 forRowAtIndexPath:(id)arg3;
- (void)tableView:(id)arg1 didSelectRowAtIndexPath:(id)arg2;
@end
