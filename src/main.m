#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <Security/Security.h>
#import "Core.h"

static NSDictionary *WORDS;
static NSUserDefaults *prefs(void){return [NSUserDefaults standardUserDefaults];}
static NSString *langCode(void){
 NSString *l=[[prefs() objectForKey:@"language"] copy];
 if(l) return l;
 NSDictionary *meta=[WORDS objectForKey:@"_meta"];
 return [meta objectForKey:@"primary"]?:@"en";
}
static NSString *word(NSString *key){
 NSDictionary *t=[WORDS objectForKey:langCode()];
 NSString *v=[t objectForKey:key];
 if(v) return v;
 NSDictionary *en=[WORDS objectForKey:@"en"];
 v=[en objectForKey:key];
 return v?:key;
}
static BOOL darkTheme(void){return [[prefs() objectForKey:@"theme"] integerValue]==1;}
static UIColor *col(NSInteger hex){return [UIColor colorWithRed:((hex>>16)&255)/255.0 green:((hex>>8)&255)/255.0 blue:(hex&255)/255.0 alpha:1.0];}
static UIColor *cBg(void){return darkTheme()?col(0x101a18):col(0xf3f6f3);}
static UIColor *cCard(void){return darkTheme()?col(0x1e2b28):col(0xffffff);}
static UIColor *cInk(void){return darkTheme()?col(0xeef7f3):col(0x193b32);}
static UIColor *cMuted(void){return darkTheme()?col(0xadc1b9):col(0x526a61);}
static UIColor *cAccent(void){return darkTheme()?col(0x9de1c6):col(0x13634d);}
static UIColor *cStroke(void){return darkTheme()?col(0x344940):col(0xd8e3db);}

static UIImage *tabIcon(int index){
 static UIImage *icons[3];
 if(icons[index]) return icons[index];
 UIGraphicsBeginImageContextWithOptions(CGSizeMake(30,30),NO,0);
 [[UIColor whiteColor] setFill];
 UIBezierPath *path=[UIBezierPath bezierPath];
 if(index==0){
  CGPoint points[]={{1,14},{15,2},{29,14},{26,17},{25,16},{25,27},{18,27},{18,18},{12,18},{12,27},{5,27},{5,16},{4,17}};
  [path moveToPoint:points[0]];
  for(int i=1;i<13;i++) [path addLineToPoint:points[i]];
  [path closePath];
 }else if(index==1){
  for(int i=0;i<4;i++)
   [path appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(3+13*(i%2),3+13*(i/2),11,11) cornerRadius:2]];
 }else{
  for(int i=0;i<8;i++){
   UIBezierPath *tooth=[UIBezierPath bezierPathWithRoundedRect:CGRectMake(-3,-14,6,6) cornerRadius:1];
   [tooth applyTransform:CGAffineTransformRotate(CGAffineTransformMakeTranslation(15,15),i*M_PI/4)];
   [tooth fill];
  }
  [path appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(4,4,22,22)]];
  [path appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(10,10,10,10)]];
  path.usesEvenOddFillRule=YES;
 }
 [path fill];
 icons[index]=UIGraphicsGetImageFromCurrentImageContext();
 UIGraphicsEndImageContext();
 return icons[index];
}

@interface Device : NSObject
@property(nonatomic,copy) NSString *deviceID,*deviceName;
@property(nonatomic,copy) NSString *ident,*nameKey,*roomKey,*kind,*value,*detail;
@property(nonatomic) BOOL toggleable;
@end
@implementation Device
@end

static NSMutableArray *demoDevices(void){
 NSMutableArray *a=[NSMutableArray array];
 struct {const char *i,*n,*r,*k,*v,*d; int t;} rows[]={
  {"light.lamp","dev_lamp","room_living","light","on","12 W",1},
  {"switch.socket","dev_socket","room_kitchen","switch","off","0 W",1},
  {"sensor.temp","dev_temp","room_living","sensor","21.4","45 %",0},
  {"binary_sensor.door","dev_door","room_hall","sensor","closed","",0},
  {"fan.room","dev_fan","room_living","fan","on","",1},
  {"light.strip","dev_strip","room_kitchen","light","off","0 W",1},
 };
 for(int i=0;i<6;i++){
  Device *d=[[Device alloc] init];
  d.ident=[NSString stringWithUTF8String:rows[i].i];
  d.nameKey=[NSString stringWithUTF8String:rows[i].n];
  d.roomKey=[NSString stringWithUTF8String:rows[i].r];
  d.kind=[NSString stringWithUTF8String:rows[i].k];
  d.value=[NSString stringWithUTF8String:rows[i].v];
  d.detail=[NSString stringWithUTF8String:rows[i].d];
  d.toggleable=rows[i].t;
  NSDictionary *saved=[[prefs() objectForKey:@"demoStates"] objectForKey:d.ident];
  if(saved){ d.value=[saved objectForKey:@"value"]; d.detail=[saved objectForKey:@"detail"]; }
  [a addObject:d];
 }
 return a;
}
static void saveDemoState(Device *d){
 NSMutableDictionary *all=[[prefs() objectForKey:@"demoStates"] mutableCopy];
 if(!all) all=[NSMutableDictionary dictionary];
 [all setObject:[NSDictionary dictionaryWithObjectsAndKeys:d.value,@"value",d.detail,@"detail",nil] forKey:d.ident];
 [prefs() setObject:all forKey:@"demoStates"];
 [prefs() synchronize];
}
static NSString *liveKey;
static NSMutableArray *favorites(void){
 if(liveKey)return [[prefs() objectForKey:liveKey] mutableCopy]?:[NSMutableArray array];
 NSArray *f=[prefs() objectForKey:@"favorites"];
 if(f) return [f mutableCopy];
 NSMutableArray *ids=[NSMutableArray array];
 for(Device *d in demoDevices()) [ids addObject:d.ident];
 return ids;
}
static void saveFavorites(NSMutableArray *f){[prefs() setObject:f forKey:liveKey?:@"favorites"];[prefs() synchronize];}

static UILabel *makeLabel(UIView *parent,CGRect frame,NSString *text,CGFloat size,UIColor *color){
 UILabel *l=[[UILabel alloc] initWithFrame:frame];
 l.text=text; l.font=[UIFont systemFontOfSize:size]; l.textColor=color; l.backgroundColor=[UIColor clearColor];
 l.adjustsFontSizeToFitWidth=YES; l.minimumFontSize=size*0.6;
 [parent addSubview:l];
 return l;
}

@interface StandbyView : UIView
@property(nonatomic,copy) NSString *bigTime,*bigDate,*weather;
@end
@implementation StandbyView
-(void)drawRect:(CGRect)r{
 [col(0x050909) setFill]; UIRectFill(r);
}
@end

static BOOL hasStandby(void){return standbyAllowed(UI_USER_INTERFACE_IDIOM());}
static NSArray *schedule(void){
 NSArray *a=[prefs() arrayForKey:@"standbySchedule"];
 return a.count==5?a:@[@18,@5,@480,@1320,@60];
}
#import "Login.h"
@class Root;
@interface Onboard : UIViewController
@property(nonatomic,weak) Root *root;
@property(nonatomic) int step;
@end
@interface Root : UIViewController <UITableViewDelegate,UITableViewDataSource,UISearchBarDelegate>
@property(nonatomic,strong) UIWindow *window;
@property(nonatomic,strong) UITabBarController *tabs;
@property(nonatomic,strong) UIView *standby;
@property(nonatomic,strong) UILabel *sbTime,*sbDate,*sbWeather,*sbBattery;
@property(nonatomic,strong) NSMutableArray *sbStats;
@property(nonatomic,strong) NSTimer *idleTimer,*clockTimer;
@property(nonatomic) CGFloat beforeBrightness;
@property(nonatomic,strong) NSDate *sleepStart;
@property(nonatomic,strong) UILabel *wakeHint;
@property(nonatomic) BOOL holding,alertOpen;
@property(nonatomic,strong) NSDateFormatter *timeFmt,*dateFmt;
@property(nonatomic,strong) NSMutableArray *devices;
@property(nonatomic,strong) Login *session;
@property(nonatomic,strong) NSDate *lastAttempt;
@property(nonatomic,strong) UITableView *table;
@property(nonatomic,strong) UISearchBar *search;
@property(nonatomic,copy) NSString *filter;
@property(nonatomic,strong) NSArray *sections;
@end

@implementation Root
-(BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)o{
 return hasStandby()?UIInterfaceOrientationIsLandscape(o):o==UIInterfaceOrientationPortrait;
}
-(void)viewDidLayoutSubviews{
 [super viewDidLayoutSubviews];
 CGSize size=self.view.bounds.size;
 if(!self.tabs||(hasStandby()&&size.width<=size.height))return;
 if(self.tabs.view.tag!=(NSInteger)size.width){
  self.tabs.view.tag=(NSInteger)size.width;
  self.tabs.view.frame=self.view.bounds;
  [self rebuildTabs];
 }
}
-(NSDateFormatter*)makeFmt:(NSString*)f locale:(NSString*)loc{
 NSDateFormatter *df=[[NSDateFormatter alloc] init];
 [df setLocale:[[NSLocale alloc] initWithLocaleIdentifier:loc]];
 [df setDateFormat:f];
 return df;
}
-(UILabel*)nightLabel:(CGRect)f size:(CGFloat)s color:(UIColor*)c{
 UILabel *l=makeLabel(self.standby,f,@"",s,c);
 l.textAlignment=NSTextAlignmentCenter;
 return l;
}
-(void)buildStandby{
 self.standby=[[UIView alloc] initWithFrame:self.view.bounds];
 self.standby.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 self.standby.backgroundColor=[UIColor blackColor];
 self.standby.hidden=YES;
 UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];
 b.frame=self.standby.bounds; b.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 [b addTarget:self action:@selector(wake) forControlEvents:UIControlEventTouchUpInside];
 [self.standby addSubview:b];
 self.sbBattery=[self nightLabel:CGRectZero size:21 color:col(0x95b0a5)];
 self.sbTime=[self nightLabel:CGRectZero size:180 color:col(0xd2e4dc)];
 self.sbDate=[self nightLabel:CGRectZero size:36 color:col(0x95b0a5)];
 self.sbWeather=[self nightLabel:CGRectZero size:40 color:col(0xa4d8c6)];
 self.sbWeather.adjustsFontSizeToFitWidth=YES;
 self.sbStats=[NSMutableArray array];
 for(int i=0;i<4;i++){
  UILabel *stat=[self nightLabel:CGRectZero size:24 color:col(0xc5dbd2)];
  stat.numberOfLines=2;[self.sbStats addObject:stat];
 }
 self.wakeHint=[self nightLabel:CGRectZero size:18 color:col(0x789189)];
 [self.view addSubview:self.standby];
}
-(void)showStandby:(id)sender{
 if(!hasStandby()||!self.standby)return;
 if(self.standby&&!self.standby.hidden) return;
 if(self.presentedViewController||self.alertOpen||self.search.isFirstResponder) { [self armIdle];return; }
 [self.idleTimer invalidate];
 self.sleepStart=[NSDate date];
 CGFloat w=self.view.bounds.size.width-84,h=self.view.bounds.size.height;
 self.sbTime.transform=self.sbDate.transform=CGAffineTransformIdentity;
 self.sbBattery.frame=CGRectMake(42,26,w,38);
 self.sbTime.frame=CGRectMake(42,h*.15,w,210);
 self.sbDate.frame=CGRectMake(42,h*.15+220,w,52);
 self.sbWeather.frame=CGRectMake(42,h*.64,w,60);
 for(int i=0;i<4;i++)[[self.sbStats objectAtIndex:i] setFrame:CGRectMake(42+i*w/4,h*.76,w/4-6,72)];
 self.wakeHint.frame=CGRectMake(42,h-73,w,36);
 self.wakeHint.text=word(@"tapToWake");
 self.beforeBrightness=[UIScreen mainScreen].brightness;
 self.standby.hidden=NO;
 [self updateClock];
 [self.standby.superview bringSubviewToFront:self.standby];
}
-(void)wake{
 if(!self.standby||self.standby.hidden) return;
 self.standby.hidden=YES;
 [UIScreen mainScreen].brightness=self.beforeBrightness;
 [self armIdle];
}
-(void)armIdle{
 if(!hasStandby())return;
 [self.idleTimer invalidate]; self.idleTimer=nil;
 if(self.standby.hidden&&!self.holding&&UIApplication.sharedApplication.applicationState==UIApplicationStateActive)
  self.idleTimer=[NSTimer scheduledTimerWithTimeInterval:[[schedule() objectAtIndex:4] doubleValue] target:self selector:@selector(showStandby:) userInfo:nil repeats:NO];
}
-(void)onTouch:(NSNotification*)note{
 self.holding=[note.object boolValue];
 if(self.standby.hidden) [self armIdle];
}
-(void)updateClock{
 NSDate *now=[NSDate date];
 if(self.standby&&!self.standby.hidden){
  NSArray *a=schedule();
  NSDateComponents *p=[[NSCalendar currentCalendar] components:NSHourCalendarUnit|NSMinuteCalendarUnit fromDate:now];
  BOOL day=daytime(p.hour*60+p.minute,[[a objectAtIndex:2]intValue],[[a objectAtIndex:3]intValue]);
  CGFloat target=dimLevel(self.beforeBrightness,[[a objectAtIndex:day?0:1]intValue]);
  if(fabs(UIScreen.mainScreen.brightness-target)>.001) UIScreen.mainScreen.brightness=target;
  int slot=shiftSlot((unsigned)MAX(0,[now timeIntervalSinceDate:self.sleepStart]));
  CGFloat x[]={0,24,-20,-12},y[]={0,-12,8,-8};
  self.sbTime.transform=self.sbDate.transform=CGAffineTransformMakeTranslation(x[slot],y[slot]);
 }
 self.timeFmt.timeZone=[NSTimeZone localTimeZone];
 self.dateFmt.timeZone=[NSTimeZone localTimeZone];
 NSString *t=[self.timeFmt stringFromDate:now];
 NSString *d=[self.dateFmt stringFromDate:now];
 self.sbTime.text=t; self.sbDate.text=d;
 UIButton *clockBtn=(UIButton*)[self.view viewWithTag:9001];
 if(clockBtn) [clockBtn setTitle:t forState:UIControlStateNormal];
 if(!hasStandby())return;
 UIDevice *dev=[UIDevice currentDevice];
 int pct=-1;
 if(dev.batteryLevel>=0) pct=(int)(dev.batteryLevel*100+0.5);
 NSString *state=dev.batteryState==UIDeviceBatteryStateCharging?word(@"charging"):dev.batteryState==UIDeviceBatteryStateFull?word(@"charged"):@"";
 self.sbBattery.text=pct<0?@"iPad —":[NSString stringWithFormat:@"iPad %d%% %@",pct,state];
 if(self.standby.hidden)return;
 for(UILabel *stat in self.sbStats)stat.text=@"";
 self.sbWeather.text=@"";
 if(self.session){
  if(self.session.offline||!self.session.updated||-self.session.updated.timeIntervalSinceNow>45){
   self.sbWeather.text=word(@"noData");return;
  }
  NSArray *ids=favorites();
  NSMutableDictionary *byID=[NSMutableDictionary dictionary];
  Device *weather=nil;
  for(Device *item in self.devices){
   if([item.value isEqual:@"unknown"]||[item.value isEqual:@"unavailable"])continue;
   if([item.kind isEqual:@"weather"]){
    if(!weather||[ids containsObject:item.ident])weather=item;
   }else [byID setObject:item forKey:item.ident];
  }
  if(weather)self.sbWeather.text=[self displayValue:weather];
  int i=0;
  for(NSString *ident in ids){
   Device *item=[byID objectForKey:ident];
   if(!item)continue;
   UILabel *stat=[self.sbStats objectAtIndex:i++];
   stat.text=[NSString stringWithFormat:@"%@\n%@",item.nameKey,[self displayValue:item]];
   if(i==4)break;
  }
  return;
 }
 for(Device *d in self.devices)
  if([d.ident isEqualToString:@"sensor.temp"])
    self.sbWeather.text=[NSString stringWithFormat:@"DEMO  ·  %@ %@ °C · %@",word(@"indoor"),d.value,d.detail];
}
-(void)clockTick{
 [self updateClock];
 if(self.session){
  UILabel *status=(UILabel*)[self.tabs.view viewWithTag:9002];
  if(self.session.invalid)status.text=word(@"expiredSession");
  else if(self.session.offline)status.text=word(@"reconnect");
  else if(!self.session.updated)status.text=word(@"connecting");
 }
 if(self.session&&!self.presentedViewController&&!self.alertOpen&&!self.session.request&&(self.tabs.selectedIndex==0||(self.standby&&!self.standby.hidden))&&
    (!self.lastAttempt||self.lastAttempt.timeIntervalSinceNow < -10)){
  self.lastAttempt=[NSDate date];
  [self.session fetch:nil];
 }
}
-(UIViewController*)homeView{
 UIViewController *vc=[[UIViewController alloc] init];
 vc.title=word(@"home");
 vc.view.backgroundColor=cBg();
 vc.view.frame=self.view.bounds;
 CGRect bounds=vc.view.bounds;
 UILabel *title=makeLabel(vc.view,CGRectMake(16,14,180,34),@"HAmini",26,cInk());
 title.font=[UIFont boldSystemFontOfSize:26];
 if(!self.session)makeLabel(vc.view,CGRectMake(122,24,60,20),@"DEMO",12,cAccent());
 UIButton *clock=[UIButton buttonWithType:UIButtonTypeCustom];
 clock.frame=CGRectMake(bounds.size.width-110,10,94,44);
 [clock setTitle:@"--:--" forState:UIControlStateNormal];
 [clock setTitleColor:cAccent() forState:UIControlStateNormal];
 clock.titleLabel.font=[UIFont boldSystemFontOfSize:22];
 clock.tag=9001;
 clock.userInteractionEnabled=hasStandby();
 if(hasStandby()) [clock addTarget:self action:@selector(showStandby:) forControlEvents:UIControlEventTouchUpInside];
 [vc.view addSubview:clock];
 UILabel *status=makeLabel(vc.view,CGRectMake(16,50,bounds.size.width-32,24),self.session?[NSString stringWithFormat:@"%@ · %lu",word(@"snapshot"),(unsigned long)self.devices.count]:[NSString stringWithFormat:@"%@ 5.8 °C",word(@"outdoor")],16,cMuted());
 status.tag=9002;status.adjustsFontSizeToFitWidth=YES;
 if(self.session&&!self.session.updated)status.text=word(@"connecting");
 UIScrollView *scroll=[[UIScrollView alloc] initWithFrame:CGRectMake(0,86,bounds.size.width,bounds.size.height-86)];
 scroll.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 [vc.view addSubview:scroll];
 int cols=columns((int)bounds.size.width);
 CGFloat margin=12,gap=10;
 CGFloat tw=(bounds.size.width-margin*2-gap*(cols-1))/cols;
 CGFloat th=112;
 NSMutableArray *favs=favorites();
 int idx=0;
 for(Device *d in self.devices){
  if(![favs containsObject:d.ident]) continue;
  int row=idx/cols, c=idx%cols; idx++;
  UIButton *tile=[UIButton buttonWithType:UIButtonTypeCustom];
  tile.frame=CGRectMake(margin+c*(tw+gap),12+row*(th+10),tw,th);
  tile.backgroundColor=[d.value isEqualToString:@"on"]?col(0x164b40):cCard();
  tile.layer.cornerRadius=16; tile.layer.borderWidth=1; tile.layer.borderColor=[cStroke() CGColor];
  tile.tag=1000+ (int)[self.devices indexOfObject:d];
  [tile addTarget:self action:@selector(tileTap:) forControlEvents:UIControlEventTouchUpInside];
  UIView *dot=[[UIView alloc] initWithFrame:CGRectMake(14,14,34,34)];
  dot.layer.cornerRadius=17;
  dot.backgroundColor=[d.value isEqualToString:@"on"]?col(0xf2c94c):cAccent();
  [tile addSubview:dot];
  UILabel *nm=makeLabel(tile,CGRectMake(14,56,tw-24,26),word(d.nameKey),17,[d.value isEqualToString:@"on"]?[UIColor whiteColor]:cInk());
  nm.font=[UIFont boldSystemFontOfSize:17];
  NSString *val=[self displayValue:d];
  makeLabel(tile,CGRectMake(14,84,tw-24,22),val,15,[d.value isEqualToString:@"on"]?col(0xb9f5df):cMuted());
  [scroll addSubview:tile];
 }
 scroll.contentSize=CGSizeMake(bounds.size.width,12+((idx+cols-1)/cols)*(th+10)+8);
 return vc;
}
-(NSString*)displayValue:(Device*)d{
 if(self.session)return [NSString stringWithFormat:@"%@ %@",d.value,d.detail];
 if([d.kind isEqualToString:@"sensor"]){
  if([d.ident isEqualToString:@"sensor.temp"]) return [NSString stringWithFormat:@"%@ °C · %@",d.value,d.detail];
  return [d.value isEqualToString:@"closed"]?word(@"closed"):d.value;
 }
 NSString *base=[d.value isEqualToString:@"on"]?word(@"on"):word(@"off");
 if(d.detail.length&&![d.detail isEqualToString:@"0 W"]) return [base stringByAppendingFormat:@" · %@",d.detail];
 if(d.detail.length) return [base stringByAppendingFormat:@" · %@",d.detail];
 return base;
}
-(void)tileTap:(UIButton*)b{
 int i=(int)b.tag-1000;
 if(i<0||i>=(int)self.devices.count) return;
 Device *d=[self.devices objectAtIndex:i];
 if(self.session.request||self.session.offline||self.session.invalid)return;
 self.alertOpen=YES;
 if(!d.toggleable){
  UIAlertView *a=[[UIAlertView alloc] initWithTitle:word(d.nameKey) message:[self displayValue:d] delegate:self cancelButtonTitle:word(@"ok") otherButtonTitles:nil];
  [a show];
  return;
 }
 BOOL on=[d.value isEqualToString:@"on"];
 NSString *title=[NSString stringWithFormat:@"%@ %@",on?word(@"turnOff"):word(@"turnOn"),word(d.nameKey)];
 UIAlertView *a=[[UIAlertView alloc] initWithTitle:title message:nil delegate:self cancelButtonTitle:word(@"cancel") otherButtonTitles:word(@"confirm"),nil];
 a.tag=2000+i;
 [a show];
}
-(void)alertView:(UIAlertView*)a clickedButtonAtIndex:(NSInteger)idx{
 self.alertOpen=NO;[self armIdle];
 if(idx==1&&a.tag>=2000){
  int i=(int)a.tag-2000;
  Device *d=[self.devices objectAtIndex:i];
  if(self.session){
   if(canSwitch(d.kind.UTF8String,d.value.UTF8String,-self.session.updated.timeIntervalSinceNow))self.session.command=d;
   else [[[UIAlertView alloc]initWithTitle:word(@"snapshot") message:word(@"retryState") delegate:nil cancelButtonTitle:word(@"ok") otherButtonTitles:nil] show];
   [self.session fetch:nil];return;
  }
  BOOL on=[d.value isEqualToString:@"on"];
  d.value=on?@"off":@"on";
  if([d.detail hasSuffix:@" W"]) d.detail=on?@"0 W":([d.ident isEqualToString:@"light.lamp"]?@"12 W":@"24 W");
  saveDemoState(d);
  [self rebuildTabs];
 }
}
-(UIViewController*)devicesView{
 UIViewController *vc=[[UIViewController alloc] init];
 vc.title=word(@"devicesTab");
 vc.view.frame=self.view.bounds;
 vc.view.backgroundColor=cBg();
 self.search=[[UISearchBar alloc] initWithFrame:CGRectMake(0,0,self.view.bounds.size.width,44)];
 self.search.delegate=self;
 self.search.text=self.filter;
 self.sections=nil;
 self.search.placeholder=word(@"search");
 [vc.view addSubview:self.search];
 self.table=[[UITableView alloc] initWithFrame:CGRectMake(0,44,self.view.bounds.size.width,self.view.bounds.size.height-44) style:UITableViewStylePlain];
 self.table.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 self.table.delegate=self; self.table.dataSource=self;
 self.table.backgroundColor=cBg();
 [vc.view addSubview:self.table];
 return vc;
}
-(void)groupDevices{
 NSMutableDictionary *groups=[NSMutableDictionary dictionary];
 NSMutableArray *out=[NSMutableArray array];
 for(Device *d in self.devices){
  NSString *room=self.session?(d.roomKey.length?d.roomKey:word(@"noRoom")):word(d.roomKey);
  NSString *name=d.deviceName.length?d.deviceName:(d.deviceID.length?d.nameKey:word(@"unbound"));
  NSString *hay=[NSString stringWithFormat:@"%@ %@ %@ %@",self.session?d.nameKey:word(d.nameKey),room,name,d.ident];
  if(self.filter.length&&[hay rangeOfString:self.filter options:NSCaseInsensitiveSearch].location==NSNotFound)continue;
  NSArray *key=@[room,d.deviceID?:@""];
  NSMutableArray *items=[groups objectForKey:key];
  if(!items){
   items=[NSMutableArray array];[groups setObject:items forKey:key];
   NSString *title=self.session?[NSString stringWithFormat:@"%@ · %@",room,name]:room;
   [out addObject:@[title,items]];
  }
  [items addObject:d];
 }
 [out sortUsingComparator:^NSComparisonResult(NSArray *a,NSArray *b){
  return [[a objectAtIndex:0] localizedCaseInsensitiveCompare:[b objectAtIndex:0]];
 }];
 self.sections=out;
}
-(NSInteger)numberOfSectionsInTableView:(UITableView*)t{
 [self groupDevices];return self.sections.count;
}
-(NSString*)tableView:(UITableView*)t titleForHeaderInSection:(NSInteger)s{
 return [[self.sections objectAtIndex:s] objectAtIndex:0];
}
-(NSArray*)itemsAt:(NSInteger)s{return [[self.sections objectAtIndex:s] objectAtIndex:1];}
-(NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s{return [self itemsAt:s].count;}
-(UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)ip{
 static NSString *cid=@"dev";
 UITableViewCell *cell=[t dequeueReusableCellWithIdentifier:cid];
 if(!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
 Device *d=[[self itemsAt:ip.section] objectAtIndex:ip.row];
 cell.textLabel.text=self.session?d.nameKey:word(d.nameKey);
 cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",[self displayValue:d],d.ident];
 cell.backgroundColor=cCard();
 cell.textLabel.textColor=cInk();
 cell.detailTextLabel.textColor=cMuted();
 NSMutableArray *favs=favorites();
 cell.accessoryType=[favs containsObject:d.ident]?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
 return cell;
}
-(void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)ip{
 [t deselectRowAtIndexPath:ip animated:YES];
 Device *d=[[self itemsAt:ip.section] objectAtIndex:ip.row];
 NSMutableArray *favs=favorites();
 if([favs containsObject:d.ident]) [favs removeObject:d.ident]; else [favs addObject:d.ident];
 saveFavorites(favs);
 [t reloadData];
 [self refreshHome];
}
-(void)refreshHome{
 UIViewController *old=[self.tabs.viewControllers objectAtIndex:0];
 UIViewController *home=[self homeView];
 home.tabBarItem=old.tabBarItem;
 UIScrollView *before=(id)old.view.subviews.lastObject,*after=(id)home.view.subviews.lastObject;
 if([before isKindOfClass:UIScrollView.class]&&[after isKindOfClass:UIScrollView.class])
  after.contentOffset=CGPointMake(0,MAX(0,MIN(before.contentOffset.y,after.contentSize.height-after.bounds.size.height)));
 NSMutableArray *tabs=[self.tabs.viewControllers mutableCopy];
 [tabs replaceObjectAtIndex:0 withObject:home];
 NSUInteger index=self.tabs.selectedIndex;
 self.tabs.viewControllers=tabs;self.tabs.selectedIndex=index;
 [self updateClock];
}
-(void)searchBar:(UISearchBar*)s textDidChange:(NSString*)t{
 self.filter=t;
 if(self.table) [self.table reloadData];
}
-(UIViewController*)settingsView{
 UIViewController *vc=[[UIViewController alloc] init];
 vc.title=word(@"settings");
 vc.view.backgroundColor=cBg();
 CGFloat w=self.view.bounds.size.width/(hasStandby()?2:1);
 makeLabel(vc.view,CGRectMake(16,20,w-32,26),word(@"language"),18,cInk());
 UISegmentedControl *lang=[[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:word(@"langLocal"),@"English",nil]];
 lang.frame=CGRectMake(16,52,w-32,40);
 lang.selectedSegmentIndex=[langCode() isEqualToString:@"en"]?1:0;
 lang.tag=3001;
 [lang addTarget:self action:@selector(langChanged:) forControlEvents:UIControlEventValueChanged];
 [vc.view addSubview:lang];
 makeLabel(vc.view,CGRectMake(16,116,w-32,26),word(@"theme"),18,cInk());
 UISegmentedControl *theme=[[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:word(@"light"),word(@"dark"),nil]];
 theme.frame=CGRectMake(16,148,w-32,40);
 theme.selectedSegmentIndex=darkTheme()?1:0;
 theme.tag=3002;
 [theme addTarget:self action:@selector(themeChanged:) forControlEvents:UIControlEventValueChanged];
 [vc.view addSubview:theme];
 if(hasStandby()){
 UIButton *sb=[UIButton buttonWithType:UIButtonTypeRoundedRect];
 sb.frame=CGRectMake(16,216,w-32,50);
 [sb setTitle:word(@"standbyNow") forState:UIControlStateNormal];
 [sb addTarget:self action:@selector(showStandby:) forControlEvents:UIControlEventTouchUpInside];
 [vc.view addSubview:sb];
 }
 UIButton *reset=[UIButton buttonWithType:UIButtonTypeRoundedRect];
 reset.frame=CGRectMake(16,hasStandby()?282:216,w-32,50);
 [reset setTitle:word(@"resetOnboarding") forState:UIControlStateNormal];
 [reset addTarget:self action:@selector(resetOnboarding) forControlEvents:UIControlEventTouchUpInside];
 [vc.view addSubview:reset];
 UIButton *logout=[UIButton buttonWithType:UIButtonTypeRoundedRect];
 logout.frame=CGRectMake(16,hasStandby()?348:282,w-32,50);
 [logout setTitle:word(@"logout") forState:UIControlStateNormal];
 [logout addTarget:self action:@selector(logout) forControlEvents:UIControlEventTouchUpInside];
 [vc.view addSubview:logout];
 if(!hasStandby())return vc;
 NSArray *keys=@[@"dayLevel",@"nightLevel",@"dayStart",@"nightStart",@"delay"];
 for(int i=0;i<5;i++){
  CGFloat y=56+i*64;
  makeLabel(vc.view,CGRectMake(w+16,y,w-248,40),word([keys objectAtIndex:i]),18,cInk());
  UILabel *label=makeLabel(vc.view,CGRectMake(2*w-222,y,90,40),@"",19,cAccent());
  label.tag=600+i;
  UIStepper *step=[[UIStepper alloc]initWithFrame:CGRectMake(2*w-118,y+5,94,30)];
  step.tag=500+i;
  step.maximumValue=i<2?100:i<4?1425:1800;
  step.minimumValue=i<2?1:i<4?0:15;
  step.stepValue=i<2?1:15;
  step.wraps=i==2||i==3;
  step.value=[[schedule() objectAtIndex:i] doubleValue];
  [vc.view addSubview:step];
  [self describeStep:step];
  [step addTarget:self action:@selector(changeStep:) forControlEvents:UIControlEventValueChanged];
 }
 makeLabel(vc.view,CGRectMake(w+16,376,w-156,42),word(@"panel"),18,cInk());
 UISwitch *panel=[[UISwitch alloc]initWithFrame:CGRectMake(2*w-118,380,94,30)];
 panel.on=[prefs() boolForKey:@"panel"];
 [panel addTarget:self action:@selector(panelChanged:) forControlEvents:UIControlEventValueChanged];
 [vc.view addSubview:panel];
 return vc;
}
-(void)panelChanged:(UISwitch*)sender{
 if(!hasStandby())return;
 [prefs() setBool:sender.on forKey:@"panel"];
 UIApplication.sharedApplication.idleTimerDisabled=sender.on;
}
-(void)describeStep:(UIStepper*)s{
 int n=s.value,i=s.tag-500;
 UILabel *label=(UILabel*)[s.superview viewWithTag:s.tag+100];
 label.text=i<2?[NSString stringWithFormat:@"%d %%",n]:i<4?[NSString stringWithFormat:@"%02d:%02d",n/60,n%60]:[NSString stringWithFormat:@"%d",n];
}
-(void)changeStep:(UIStepper*)s{
 NSMutableArray *a=[schedule() mutableCopy];
 NSInteger i=s.tag-500;
 if((i==2||i==3)&&s.value==[[a objectAtIndex:5-i] doubleValue]){
  s.value=[[a objectAtIndex:i] doubleValue];
  self.alertOpen=YES;
  [[[UIAlertView alloc]initWithTitle:word(@"different") message:nil delegate:self cancelButtonTitle:word(@"ok") otherButtonTitles:nil] show];
  return;
 }
 [a replaceObjectAtIndex:i withObject:@((int)s.value)];
 [prefs() setObject:a forKey:@"standbySchedule"];
 [self describeStep:s];[self armIdle];
}
-(void)langChanged:(UISegmentedControl*)s{
 NSDictionary *meta=[WORDS objectForKey:@"_meta"];
 [prefs() setObject:s.selectedSegmentIndex==1?@"en":[meta objectForKey:@"primary"] forKey:@"language"];
 [prefs() synchronize];
 [self rebuildTabs];
}
-(void)themeChanged:(UISegmentedControl*)s{
 [prefs() setObject:[NSNumber numberWithInteger:s.selectedSegmentIndex] forKey:@"theme"];
 [prefs() synchronize];
 [self rebuildTabs];
}
-(void)resetOnboarding{
 if(self.session.active&&!forgetSession()){
  [[[UIAlertView alloc]initWithTitle:@"Keychain" message:word(@"storageError") delegate:nil cancelButtonTitle:word(@"ok") otherButtonTitles:nil] show];return;
 }
 [prefs() removeObjectForKey:@"liveLogin"];
 [self.session clear];self.session.loaded=nil;self.session=nil;liveKey=nil;
 self.devices=demoDevices();
 [prefs() setBool:NO forKey:@"onboarded"];
 [prefs() synchronize];
 [self showOnboarding];
}
-(void)logout{
 if(self.session){[self resetOnboarding];return;}
 [prefs() removeObjectForKey:@"demoStates"];
 [prefs() removeObjectForKey:@"favorites"];
 [prefs() synchronize];
 self.devices=demoDevices();
 [self rebuildTabs];
}
-(void)rebuildTabs{
 if(!self.tabs) return;
 self.dateFmt=[self makeFmt:@"EEEE, d MMMM" locale:[langCode() isEqualToString:@"en"]?@"en_US":[[WORDS objectForKey:@"_meta"] objectForKey:@"dateLocale"]];
 UIViewController *h=[self homeView];
 UIViewController *d=[self devicesView];
 UIViewController *s=[self settingsView];
 h.tabBarItem.title=word(@"home");
 d.tabBarItem.title=word(@"devicesTab");
 s.tabBarItem.title=word(@"settings");
 h.tabBarItem.image=tabIcon(0);
 d.tabBarItem.image=tabIcon(1);
 s.tabBarItem.image=tabIcon(2);
 self.tabs.viewControllers=[NSArray arrayWithObjects:h,d,s,nil];
 self.tabs.selectedIndex=0;
}
-(void)viewDidLoad{
 [super viewDidLoad];
 self.view.backgroundColor=cBg();
 NSData *data=[NSData dataWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"local" ofType:@"json"]];
 WORDS=[NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
 self.devices=demoDevices();
 if([prefs() boolForKey:@"liveLogin"]){
  Login *client=[Login new];
  if([prefs() boolForKey:@"savedLogin"]&&[client restoreSession]){
   self.session=client;self.devices=[NSMutableArray array];
   liveKey=[@"favorites:" stringByAppendingString:client.origin];
   __weak Root *root=self;
   client.loaded=^(NSMutableArray *rows){
    root.devices=rows;[root.table reloadData];[root refreshHome];
   };
  }else [prefs() setBool:NO forKey:@"onboarded"];
 }
 if(hasStandby()) [[UIDevice currentDevice] setBatteryMonitoringEnabled:YES];
 self.timeFmt=[self makeFmt:@"HH:mm" locale:@"en_US_POSIX"];
 NSDictionary *meta=[WORDS objectForKey:@"_meta"];
 NSString *loc=[[meta objectForKey:@"dateLocale"] copy];
 self.dateFmt=[self makeFmt:@"EEEE, d MMMM" locale:loc.length?loc:@"en_US"];
 self.tabs=[[UITabBarController alloc] init];
 [self addChildViewController:self.tabs];
 self.tabs.view.frame=self.view.bounds;
 self.tabs.view.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 [self.view addSubview:self.tabs.view];
 [self.tabs didMoveToParentViewController:self];
 [self rebuildTabs];
 if(hasStandby()) [self buildStandby];
 self.clockTimer=[NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(clockTick) userInfo:nil repeats:YES];
 NSNotificationCenter *nc=[NSNotificationCenter defaultCenter];
 if(hasStandby()) [nc addObserver:self selector:@selector(onTouch:) name:@"HAMiniTouch" object:nil];
 [self updateClock];
 [self armIdle];
}
-(void)viewDidAppear:(BOOL)animated{
 [super viewDidAppear:animated];
 if(![[prefs() objectForKey:@"onboarded"] boolValue]&&!self.presentedViewController) [self showOnboarding];
}
-(void)showOnboarding{
 Onboard *ob=[[Onboard alloc] init];
 ob.root=self;
 ob.modalPresentationStyle=UIModalPresentationFormSheet;
 [self presentViewController:ob animated:YES completion:nil];
}
-(void)finishOnboarding{ [self rebuildTabs]; }
@end

@implementation Onboard
-(BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)o{
 return hasStandby()?UIInterfaceOrientationIsLandscape(o):o==UIInterfaceOrientationPortrait;
}
-(UIButton*)bigButton:(NSString*)title frame:(CGRect)f action:(SEL)s selected:(BOOL)sel{
 UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];
 b.frame=f;
 b.layer.cornerRadius=14; b.layer.borderWidth=1; b.layer.borderColor=[cStroke() CGColor];
 b.backgroundColor=sel?cAccent():cCard();
 [b setTitle:title forState:UIControlStateNormal];
 [b setTitleColor:sel?(darkTheme()?col(0x101a18):[UIColor whiteColor]):cAccent() forState:UIControlStateNormal];
 b.titleLabel.font=[UIFont boldSystemFontOfSize:18];
 [b addTarget:self action:s forControlEvents:UIControlEventTouchUpInside];
 [self.view addSubview:b];
 return b;
}
-(void)render{
 for(UIView *v in [self.view.subviews copy]) [v removeFromSuperview];
 [self.view setBackgroundColor:cBg()];
 CGFloat w=self.view.bounds.size.width;
 makeLabel(self.view,CGRectMake(20,24,w-40,34),@"HAmini",28,cInk()).font=[UIFont boldSystemFontOfSize:28];
 makeLabel(self.view,CGRectMake(20,64,w-40,24),[NSString stringWithFormat:@"%d / 4",self.step+1],14,cMuted());
 NSArray *titles=[NSArray arrayWithObjects:word(@"chooseLanguage"),word(@"appearance"),word(@"connection"),word(@"yourDevices"),nil];
 makeLabel(self.view,CGRectMake(20,100,w-40,40),[titles objectAtIndex:self.step],26,cInk()).font=[UIFont boldSystemFontOfSize:26];
 if(self.step==0){
  [self bigButton:word(@"langLocal") frame:CGRectMake(20,170,w-40,64) action:@selector(pickLocal) selected:![langCode() isEqualToString:@"en"]];
  [self bigButton:@"English" frame:CGRectMake(20,250,w-40,64) action:@selector(pickEnglish) selected:[langCode() isEqualToString:@"en"]];
 }else if(self.step==1){
  UIButton *light=[self bigButton:word(@"light") frame:CGRectMake(20,170,(w-52)/2,150) action:@selector(pickLight) selected:!darkTheme()];
  makeLabel(light,CGRectMake(12,20,light.bounds.size.width-24,40),@"14:35",26,cInk()).textAlignment=NSTextAlignmentCenter;
  makeLabel(light,CGRectMake(12,80,light.bounds.size.width-24,30),@"21.4 C",18,cMuted()).textAlignment=NSTextAlignmentCenter;
  UIButton *dark=[self bigButton:word(@"dark") frame:CGRectMake(32+(w-52)/2,170,(w-52)/2,150) action:@selector(pickDark) selected:darkTheme()];
  dark.backgroundColor=col(0x101a18);
  makeLabel(dark,CGRectMake(12,20,dark.bounds.size.width-24,40),@"14:35",26,col(0xeef7f3)).textAlignment=NSTextAlignmentCenter;
  makeLabel(dark,CGRectMake(12,80,dark.bounds.size.width-24,30),@"21.4 C",18,col(0xadc1b9)).textAlignment=NSTextAlignmentCenter;
 }else if(self.step==2){
  [self bigButton:@"Home Assistant" frame:CGRectMake(20,154,w-40,56) action:@selector(connectHA) selected:YES];
  makeLabel(self.view,CGRectMake(20,226,w-40,32),word(@"demoNote"),16,cMuted());
  [self bigButton:word(@"demoMode") frame:CGRectMake(20,264,w-40,56) action:@selector(next) selected:NO];
 }else{
  NSMutableArray *favs=favorites();
  UIScrollView *sv=[[UIScrollView alloc] initWithFrame:CGRectMake(0,150,w,self.view.bounds.size.height-280)];
  sv.autoresizingMask=UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:sv];
  NSArray *all=self.root.devices;
  for(int i=0;i<(int)all.count;i++){
   Device *d=[all objectAtIndex:i];
   BOOL on=[favs containsObject:d.ident];
   UIButton *b=[self bigButton:[NSString stringWithFormat:@"%@ %@",on?@"✓":@"+",word(d.nameKey)] frame:CGRectMake(20,i*60,w-40,50) action:@selector(toggleDevice:) selected:on];
   b.tag=i;
   [b removeFromSuperview];
   [sv addSubview:b];
  }
  sv.contentSize=CGSizeMake(w,all.count*60+10);
 }
 if(self.step<2){
  CGFloat cy=self.view.bounds.size.height-118;
  [self bigButton:word(@"continueBtn") frame:CGRectMake(20,cy,w-40,56) action:@selector(next) selected:NO];
 }else if(self.step==3){
  [self bigButton:word(@"done") frame:CGRectMake(20,self.view.bounds.size.height-118,w-40,56) action:@selector(finish) selected:NO];
 }
 if(self.step>0){
  UIButton *back=[UIButton buttonWithType:UIButtonTypeCustom];
  back.frame=CGRectMake(20,self.view.bounds.size.height-52,100,34);
  [back setTitle:word(@"back") forState:UIControlStateNormal];
  [back setTitleColor:cAccent() forState:UIControlStateNormal];
  [back addTarget:self action:@selector(backStep) forControlEvents:UIControlEventTouchUpInside];
  [self.view addSubview:back];
 }
}
-(void)viewDidLoad{[super viewDidLoad];[self render];}
-(void)viewDidLayoutSubviews{
 [super viewDidLayoutSubviews];
 if(self.view.tag!=(NSInteger)self.view.bounds.size.width){
  self.view.tag=(NSInteger)self.view.bounds.size.width;
  [self render];
 }
}
-(void)pickLocal{[prefs() setObject:[[WORDS objectForKey:@"_meta"] objectForKey:@"primary"] forKey:@"language"];[prefs() synchronize];[self render];}
-(void)pickEnglish{[prefs() setObject:@"en" forKey:@"language"];[prefs() synchronize];[self render];}
-(void)pickLight{[prefs() setObject:[NSNumber numberWithInteger:0] forKey:@"theme"];[prefs() synchronize];[self render];}
-(void)pickDark{[prefs() setObject:[NSNumber numberWithInteger:1] forKey:@"theme"];[prefs() synchronize];[self render];}
-(void)next{self.step++;[self render];}
-(void)connectHA{
 Login *login=[Login new];
 __weak Login *weakLogin=login;
 __weak Onboard *wizard=self;
 __weak Root *root=self.root;
 login.loaded=^(NSMutableArray *rows){
  Login *client=weakLogin;
  if(!client)return;
  root.devices=rows;
  if(root.session==client){
   [root.table reloadData];[root refreshHome];return;
  }
  root.session=client;
  liveKey=[@"favorites:" stringByAppendingString:client.origin];
  [client dismissViewControllerAnimated:YES completion:^{[wizard next];}];
 };
 [self presentViewController:login animated:YES completion:nil];
}
-(void)backStep{
 if(self.step==3&&self.root.session){
  [self.root.session clear];self.root.session.loaded=nil;self.root.session=nil;liveKey=nil;
  self.root.devices=demoDevices();
 }
 if(self.step>0){self.step--;}[self render];
}
-(void)toggleDevice:(UIButton*)b{
 Device *d=[self.root.devices objectAtIndex:b.tag];
 NSMutableArray *favs=favorites();
 if([favs containsObject:d.ident]) [favs removeObject:d.ident]; else [favs addObject:d.ident];
 saveFavorites(favs);
 [self render];
}
-(void)finish{
 if(self.root.session){
  BOOL saved=[self.root.session saveSession];
  self.root.session.active=saved;
  if(!saved)[[[UIAlertView alloc]initWithTitle:@"Keychain" message:word(@"storageError") delegate:nil cancelButtonTitle:word(@"ok") otherButtonTitles:nil] show];
  [prefs() setBool:saved forKey:@"savedLogin"];
 }
 [prefs() setBool:self.root.session!=nil forKey:@"liveLogin"];
 [prefs() setBool:YES forKey:@"onboarded"];
 [prefs() synchronize];
 [self.root finishOnboarding];
 [self dismissViewControllerAnimated:YES completion:nil];
}
@end

@interface TouchWindow : UIWindow
@end
@implementation TouchWindow
-(void)sendEvent:(UIEvent*)event{
 [super sendEvent:event];
 if(event.type==UIEventTypeTouches){
  BOOL holding=NO;
  for(UITouch *touch in event.allTouches)
   if(touch.phase!=UITouchPhaseEnded&&touch.phase!=UITouchPhaseCancelled) holding=YES;
  [[NSNotificationCenter defaultCenter] postNotificationName:@"HAMiniTouch" object:@(holding)];
 }
}
@end

@interface App : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@property(nonatomic,strong) Root *root;
@end
@implementation App
-(void)applicationWillResignActive:(UIApplication*)app{
 if(!hasStandby())return;
 [self.root wake];
 [self.root.idleTimer invalidate];
 app.idleTimerDisabled=NO;
}
-(void)applicationDidBecomeActive:(UIApplication*)app{
 if(!hasStandby())return;
 app.idleTimerDisabled=[prefs() boolForKey:@"panel"];
 self.root.holding=NO;
 [self.root armIdle];
}
-(BOOL)application:(UIApplication*)app didFinishLaunchingWithOptions:(NSDictionary*)opts{
 self.window=hasStandby()?[[TouchWindow alloc] initWithFrame:[UIScreen mainScreen].bounds]:[[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
 self.root=[[Root alloc] init];
 self.window.rootViewController=self.root;
 [self.window makeKeyAndVisible];
 return YES;
}
@end
int main(int argc,char **argv){
 @autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass([App class]));}
}
