@interface DashPicker : UIViewController <UITableViewDelegate,UITableViewDataSource>
@property(nonatomic,strong) Login *session;
@property(nonatomic,strong) NSArray *rows;
@property(nonatomic,strong) UITableView *table;
@property(nonatomic,strong) UILabel *status;
@property(nonatomic,copy) void (^picked)(NSDictionary *);
@end

@implementation DashPicker
-(void)viewDidLoad{
 [super viewDidLoad];
 self.title=word(@"dashboards");
 self.view.backgroundColor=cBg();
 UIBarButtonItem *cancel=[[UIBarButtonItem alloc]initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(cancel)];
 self.navigationItem.leftBarButtonItem=cancel;
 CGFloat w=self.view.bounds.size.width;
 self.status=makeLabel(self.view,CGRectMake(16,12,w-32,64),word(@"loading"),14,cMuted());
 self.status.numberOfLines=3;
 self.table=[[UITableView alloc]initWithFrame:CGRectMake(0,88,w,self.view.bounds.size.height-88) style:UITableViewStylePlain];
 self.table.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 self.table.delegate=self;self.table.dataSource=self;
 self.table.backgroundColor=cBg();self.table.rowHeight=64;self.table.separatorColor=cStroke();
 [self.view addSubview:self.table];
 if(!self.session){self.status.text=word(@"wsUnavailable");return;}
 __weak DashPicker *weakSelf=self;
 [self.session listDashboards:^(NSArray *rows, NSString *error){
  DashPicker *me=weakSelf;if(!me)return;
  if(error||!rows){
   me.status.text=[NSString stringWithFormat:@"%@\n%@",word(@"importError"),error?:@""];
   return;
  }
  me.rows=rows;me.status.text=rows.count?@"":word(@"importError");
  [me.table reloadData];
 }];
}
-(void)cancel{[self dismissViewControllerAnimated:YES completion:nil];}
-(NSInteger)tableView:(UITableView*)table numberOfRowsInSection:(NSInteger)section{return self.rows.count;}
-(UITableViewCell*)tableView:(UITableView*)table cellForRowAtIndexPath:(NSIndexPath*)path{
 static NSString *ident=@"dashboard";
 UITableViewCell *cell=[table dequeueReusableCellWithIdentifier:ident];
 if(!cell)cell=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:ident];
 NSDictionary *row=[self.rows objectAtIndex:path.row];
 cell.textLabel.text=[row objectForKey:@"title"];
 cell.textLabel.textColor=cInk();
 cell.textLabel.backgroundColor=UIColor.clearColor;
 cell.textLabel.font=[UIFont systemFontOfSize:17];
 cell.detailTextLabel.text=[row objectForKey:@"detail"];
 cell.detailTextLabel.textColor=cMuted();
 cell.detailTextLabel.backgroundColor=UIColor.clearColor;
 cell.detailTextLabel.font=[UIFont systemFontOfSize:13];
 cell.backgroundColor=cCard();cell.contentView.backgroundColor=cCard();
 cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
 return cell;
}
-(void)tableView:(UITableView*)table didSelectRowAtIndexPath:(NSIndexPath*)path{
 [table deselectRowAtIndexPath:path animated:YES];
 NSDictionary *row=[self.rows objectAtIndex:path.row];
 id target=[row objectForKey:@"path"];
 if(target==[NSNull null])target=nil;
 table.userInteractionEnabled=NO;
 self.status.text=word(@"loading");
 __weak DashPicker *weakSelf=self;
 [self.session loadDashboard:target completion:^(NSDictionary *config, NSString *error){
  DashPicker *me=weakSelf;if(!me)return;
  me.table.userInteractionEnabled=YES;
  if(error||!config){me.status.text=[NSString stringWithFormat:@"%@\n%@",word(@"importError"),error?:@""];return;}
  NSArray *views=[config objectForKey:@"views"];
  NSData *raw=[NSJSONSerialization dataWithJSONObject:config options:0 error:NULL];
  if(views.count>20||!raw||raw.length>2*1024*1024){me.status.text=word(@"importTooLarge");return;}
  if(me.picked)me.picked(@{@"title":[row objectForKey:@"title"],@"path":target?:[NSNull null],@"config":config});
 }];
}
@end
