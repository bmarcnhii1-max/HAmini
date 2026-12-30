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
static UIColor *cBg(void){return darkTheme()?col(0x111419):col(0xf1f3f6);}
static UIColor *cCard(void){return darkTheme()?col(0x20252d):col(0xffffff);}
static UIColor *cInk(void){return darkTheme()?col(0xf6f8fc):col(0x192230);}
static UIColor *cMuted(void){return darkTheme()?col(0xb0b9c6):col(0x526072);}
static UIColor *cAccent(void){return darkTheme()?col(0x83c7ff):col(0x0965ad);}
static UIColor *cStroke(void){return darkTheme()?col(0x333b46):col(0xdce1e8);}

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

static UIImage *deviceIcon(Device *item){
 NSString *kind=item.kind;
 BOOL active=[item.value isEqual:@"on"];
 UIGraphicsBeginImageContextWithOptions(CGSizeMake(28,28),NO,0);
 UIColor *ink=active?([kind isEqual:@"light"]?(darkTheme()?col(0xffcc60):col(0xa35200)):cAccent()):cMuted();
 [ink setStroke];[ink setFill];
 UIBezierPath *p=[UIBezierPath bezierPath];
 p.lineWidth=2;p.lineCapStyle=kCGLineCapRound;p.lineJoinStyle=kCGLineJoinRound;
 if([kind isEqual:@"light"]){
  [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(6,2,16,16)]];
  for(int y=21;y<=24;y+=3){[p moveToPoint:CGPointMake(11,y)];[p addLineToPoint:CGPointMake(17,y)];}
 }else if([kind isEqual:@"switch"]||[kind isEqual:@"input_boolean"]){
  [p appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(2,7,24,14) cornerRadius:7]];
  [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(active?15:5,10,8,8)] fill];
 }else if([kind isEqual:@"media_player"]||[kind isEqual:@"camera"]){
  [p appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(2,4,24,16) cornerRadius:3]];
  [p moveToPoint:CGPointMake(9,24)];[p addLineToPoint:CGPointMake(19,24)];
 }else if([kind isEqual:@"climate"]||[item.detail hasPrefix:@"°"]){
  [p appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(11,2,6,17) cornerRadius:3]];
  [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(8,14,12,12)] fill];
 }else if([kind isEqual:@"weather"]){
  [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(8,8,12,12)]];
  for(int i=0;i<8;i++){
   CGFloat angle=i*M_PI/4;
   [p moveToPoint:CGPointMake(14+9*cos(angle),14+9*sin(angle))];
   [p addLineToPoint:CGPointMake(14+12*cos(angle),14+12*sin(angle))];
  }
 }else if([kind isEqual:@"fan"]){
  for(int i=0;i<4;i++){
   [p appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(11,2,6,10)]];
   [p applyTransform:CGAffineTransformMake(0,1,-1,0,28,0)];
  }
 }else{
  [p moveToPoint:CGPointMake(2,15)];[p addLineToPoint:CGPointMake(8,15)];
  [p addLineToPoint:CGPointMake(12,5)];[p addLineToPoint:CGPointMake(17,23)];
  [p addLineToPoint:CGPointMake(21,15)];[p addLineToPoint:CGPointMake(26,15)];
 }
 [p stroke];UIImage *image=UIGraphicsGetImageFromCurrentImageContext();UIGraphicsEndImageContext();return image;
}

static NSString *liveKey;
static NSMutableArray *favorites(void){
 if(liveKey)return [[prefs() objectForKey:liveKey] mutableCopy]?:[NSMutableArray array];
 return [NSMutableArray array];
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
@property(nonatomic,strong) NSDictionary *dashboard;
@property(nonatomic) NSInteger dashView;
@property(nonatomic) BOOL showDash;
@end
#import "DashPicker.h"

static BOOL haEntityLike(id value){
 if(![value isKindOfClass:[NSString class]])return NO;
 NSString *s=value;
 if(s.length<3||s.length>120)return NO;
 unichar first=[s characterAtIndex:0];
 if(first<'a'||first>'z')return NO;
 NSRange dot=[s rangeOfString:@"."];
 if(dot.location==NSNotFound||dot.location==0||dot.location==s.length-1)return NO;
 if([s rangeOfString:@"." options:0 range:NSMakeRange(dot.location+1,s.length-dot.location-1)].location!=NSNotFound)return NO;
 NSCharacterSet *ok=[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789_"];
 for(NSUInteger i=0;i<s.length;i++){
  if(i==dot.location)continue;
  if(![ok characterIsMember:[s characterAtIndex:i]])return NO;
 }
 return YES;
}
static void haAddEntity(NSMutableArray *out,NSString *ident,NSString *name){
 if(!haEntityLike(ident))return;
 for(NSDictionary *entry in out)if([[entry objectForKey:@"id"] isEqual:ident])return;
 [out addObject:@{@"id":ident,@"name":name?:@""}];
}
static void haScanEntities(id value,NSMutableArray *out,NSInteger depth){
 if(depth>10||!value)return;
 if([value isKindOfClass:[NSString class]]){
  if(haEntityLike(value)&&![out containsObject:value])[out addObject:value];
 }else if([value isKindOfClass:[NSArray class]]){
  for(id item in value)haScanEntities(item,out,depth+1);
 }else if([value isKindOfClass:[NSDictionary class]]){
  for(id key in value)haScanEntities([value objectForKey:key],out,depth+1);
 }
}
static void haEntriesFrom(id value,NSMutableArray *out){
 if([value isKindOfClass:[NSString class]]){
  haAddEntity(out,value,@"");
 }else if([value isKindOfClass:[NSArray class]]){
  for(id item in value)haEntriesFrom(item,out);
 }else if([value isKindOfClass:[NSDictionary class]]){
  id entity=[value objectForKey:@"entity"];
  if(haEntityLike(entity)){
   id name=[value objectForKey:@"name"];
   haAddEntity(out,entity,[name isKindOfClass:[NSString class]]?name:@"");
  }
  id nested=[value objectForKey:@"entities"];
  if(nested)haEntriesFrom(nested,out);
 }
}
static void haNormalizeCards(NSArray *cards,NSInteger depth,NSMutableArray *out){
 if(depth>4||![cards isKindOfClass:[NSArray class]])return;
 for(id raw in cards){
  if(out.count>=120)break;
  if(![raw isKindOfClass:[NSDictionary class]])continue;
  NSDictionary *card=raw;
  id rawType=[card objectForKey:@"type"];
  NSString *type=[rawType isKindOfClass:[NSString class]]?[rawType lowercaseString]:@"";
  if([@[@"vertical-stack",@"horizontal-stack",@"grid"] containsObject:type]){
   haNormalizeCards([card objectForKey:@"cards"],depth+1,out);continue;
  }
  if([type isEqual:@"conditional"]){
   id child=[card objectForKey:@"card"];
   if([child isKindOfClass:[NSDictionary class]])haNormalizeCards(@[child],depth+1,out);
   continue;
  }
  if([type isEqual:@"markdown"]||[type isEqual:@"heading"]||[type isEqual:@"title"]){
   id content=[card objectForKey:@"content"];
   if(!content)content=[card objectForKey:@"heading"];
   if(!content)content=[card objectForKey:@"text"];
   if([content isKindOfClass:[NSString class]]&&[content length])[out addObject:@{@"kind":@"text",@"text":content}];
   continue;
  }
  if([type isEqual:@"divider"])continue;
  NSMutableArray *entries=[NSMutableArray array];
  haEntriesFrom(card,entries);
  if([card objectForKey:@"entities"])haEntriesFrom([card objectForKey:@"entities"],entries);
  id rawTitle=[card objectForKey:@"title"];
  NSString *title=[rawTitle isKindOfClass:[NSString class]]?rawTitle:@"";
  if(entries.count==1){
   id singleName=[card objectForKey:@"name"];
   if([singleName isKindOfClass:[NSString class]]&&[singleName length]){
    NSMutableDictionary *entry=[[entries objectAtIndex:0] mutableCopy];
    [entry setObject:singleName forKey:@"name"];[entries replaceObjectAtIndex:0 withObject:entry];
   }
  }
  if(entries.count){
   [out addObject:@{@"kind":entries.count<=4?@"tiles":@"list",@"title":title,@"entries":entries}];continue;
  }
  NSMutableArray *found=[NSMutableArray array];
  haScanEntities(card,found,0);
  for(NSString *ident in found){if(entries.count>=12)break;haAddEntity(entries,ident,@"");}
  if(entries.count)[out addObject:@{@"kind":entries.count<=4?@"tiles":@"list",@"title":title,@"entries":entries}];
 }
}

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

}
-(void)clockTick{
 [self updateClock];
 if(self.session){
  UILabel *status=(UILabel*)[self.tabs.view viewWithTag:9002];
  if(self.session.invalid)status.text=word(@"expiredSession");
  else if(self.session.offline)status.text=word(@"reconnect");
  else if(!self.session.updated)status.text=word(@"connecting");
 }
 if(self.session&&!self.presentedViewController&&!self.alertOpen&&!self.session.request&&
    (self.session.changed||!self.lastAttempt||self.lastAttempt.timeIntervalSinceNow < -10)){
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
 UIButton *clock=[UIButton buttonWithType:UIButtonTypeCustom];
 clock.frame=CGRectMake(bounds.size.width-110,10,94,44);
 [clock setTitle:@"--:--" forState:UIControlStateNormal];
 [clock setTitleColor:cAccent() forState:UIControlStateNormal];
 clock.titleLabel.font=[UIFont boldSystemFontOfSize:22];
 clock.tag=9001;
 clock.userInteractionEnabled=hasStandby();
 if(hasStandby()) [clock addTarget:self action:@selector(showStandby:) forControlEvents:UIControlEventTouchUpInside];
 [vc.view addSubview:clock];
 UILabel *status=makeLabel(vc.view,CGRectMake(16,44,bounds.size.width-32,20),[NSString stringWithFormat:@"%@  ·  %lu",word(@"entities"),(unsigned long)self.session.liveCount],14,cMuted());
 status.tag=9002;status.adjustsFontSizeToFitWidth=YES;
 if(self.session&&!self.session.updated)status.text=word(@"connecting");
 CGFloat top=68;
 if(self.session&&self.dashboard){
  NSArray *items=[NSArray arrayWithObjects:word(@"favorites"),[self dashboardLabel],nil];
  UISegmentedControl *mode=[[UISegmentedControl alloc] initWithItems:items];
  mode.frame=CGRectMake(16,68,bounds.size.width-32,32);
  mode.autoresizingMask=UIViewAutoresizingFlexibleWidth;
  if([mode respondsToSelector:@selector(setTitleTextAttributes:forState:)])[mode setTitleTextAttributes:@{UITextAttributeFont:[UIFont systemFontOfSize:12]} forState:UIControlStateNormal];
  mode.selectedSegmentIndex=self.showDash?1:0;
  mode.tag=3100;
  [mode addTarget:self action:@selector(dashModeChanged:) forControlEvents:UIControlEventValueChanged];
  [vc.view addSubview:mode];
  top=110;
 }
 UIScrollView *scroll=[[UIScrollView alloc] initWithFrame:CGRectMake(0,top,bounds.size.width,bounds.size.height-top)];
 scroll.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 [vc.view addSubview:scroll];
 if(self.session&&self.dashboard&&self.showDash){
  [self renderDashboard:scroll width:bounds.size.width];
  return vc;
 }
 int cols=columns((int)bounds.size.width);
 CGFloat margin=16,gap=12;
 NSArray *favs=favorites();
 NSMutableArray *selected=[NSMutableArray array];
 for(Device *d in self.devices)if([favs containsObject:d.ident])[selected addObject:d];
 if(selected.count==1)cols=1;
 CGFloat tw=floor((bounds.size.width-2*margin-gap*(cols-1))/cols),th=116;
 int idx=0;
 makeLabel(scroll,CGRectMake(16,4,200,28),word(@"favorites"),18,cInk()).font=[UIFont boldSystemFontOfSize:18];
 for(Device *d in selected){
  int row=idx/cols,c=idx%cols;idx++;
  UIButton *tile=[UIButton buttonWithType:UIButtonTypeCustom];
  tile.frame=CGRectMake(margin+c*(tw+gap),44+row*(th+gap),tw,th);
  BOOL on=[d.value isEqual:@"on"];
  tile.backgroundColor=on?(darkTheme()?col(0x203448):col(0xe1f1ff)):cCard();
  tile.layer.cornerRadius=12;tile.layer.borderWidth=.5;tile.layer.borderColor=cStroke().CGColor;
  tile.tag=1000+ (int)[self.devices indexOfObject:d];
  [tile addTarget:self action:@selector(tileTap:) forControlEvents:UIControlEventTouchUpInside];
  UIImageView *icon=[[UIImageView alloc]initWithImage:deviceIcon(d)];
  icon.frame=CGRectMake(12,12,28,28);[tile addSubview:icon];
  if(d.toggleable){
   UIView *track=[[UIView alloc]initWithFrame:CGRectMake(tw-48,16,36,20)];
   track.userInteractionEnabled=NO;track.layer.cornerRadius=10;
   track.backgroundColor=on?col(0x1876c3):col(0x717d8b);
   UIView *knob=[[UIView alloc]initWithFrame:CGRectMake(on?18:2,2,16,16)];
   knob.backgroundColor=UIColor.whiteColor;knob.layer.cornerRadius=8;[track addSubview:knob];[tile addSubview:track];
  }
  UILabel *nm=makeLabel(tile,CGRectMake(12,40,tw-24,40),d.nameKey,15,cInk());
  nm.numberOfLines=2;
  NSString *reading=[d.kind isEqual:@"weather"]&&d.detail.length?d.detail:[self displayValue:d];
  UILabel *value=makeLabel(tile,CGRectMake(12,80,tw-24,28),reading,18,on?cAccent():cInk());
  value.font=[UIFont boldSystemFontOfSize:18];value.adjustsFontSizeToFitWidth=YES;value.minimumFontSize=11;
  [scroll addSubview:tile];
 }
 CGFloat y=44+((idx+cols-1)/cols)*(th+gap);
 UIButton *add=[UIButton buttonWithType:UIButtonTypeCustom];
 add.frame=CGRectMake(16,y,bounds.size.width-32,48);
 [add setTitle:word(@"addFavorite") forState:0];[add setTitleColor:cAccent() forState:0];
 add.backgroundColor=cCard();add.layer.cornerRadius=12;add.titleLabel.font=[UIFont systemFontOfSize:16];
 [add addTarget:self action:@selector(openList) forControlEvents:UIControlEventTouchUpInside];
 [scroll addSubview:add];scroll.contentSize=CGSizeMake(bounds.size.width,y+68);
 return vc;
}
-(NSString*)dashboardLabel{
 NSString *title=[self.dashboard objectForKey:@"title"];
 if(![title isKindOfClass:NSString.class]||!title.length)return word(@"dashboard");
 if(title.length>20)return [[title substringToIndex:18] stringByAppendingString:@"…"];
 return title;
}
-(void)dashModeChanged:(UISegmentedControl*)seg{
 if(!self.session||!self.dashboard)return;
 self.showDash=seg.selectedSegmentIndex==1;
 [prefs() setBool:self.showDash forKey:[self dashShowKey]];[prefs() synchronize];
 [self refreshHome];
}
-(void)dashViewChanged:(UISegmentedControl*)seg{
 self.dashView=seg.selectedSegmentIndex;
 [self refreshHome];
}
-(Device*)deviceForID:(NSString*)ident{
 for(Device *d in self.devices)if([d.ident isEqualToString:ident])return d;
 return nil;
}
-(UIImage*)dashIcon:(Device*)d ident:(NSString*)ident{
 if(d)return deviceIcon(d);
 Device *fallback=[Device new];fallback.ident=ident;fallback.kind=[[ident componentsSeparatedByString:@"."] objectAtIndex:0];fallback.value=@"";fallback.nameKey=ident;
 return deviceIcon(fallback);
}
-(CGFloat)renderDashTiles:(NSArray*)entries y:(CGFloat)y width:(CGFloat)width parent:(UIScrollView*)scroll{
 int cols=entries.count==1?1:columns((int)width);
 CGFloat margin=16,gap=12;
 CGFloat tw=floor((width-2*margin-gap*(cols-1))/cols),th=96;
 int idx=0;
 for(NSDictionary *entry in entries){
  NSString *ident=[entry objectForKey:@"id"];
  NSString *override=[entry objectForKey:@"name"];
  Device *d=[self deviceForID:ident];
  NSString *name=override.length?override:(d?d.nameKey:ident);
  NSString *reading=d?[self displayValue:d]:word(@"unavailable");
  BOOL on=d&&[d.value isEqualToString:@"on"];
  UIButton *tile=[UIButton buttonWithType:UIButtonTypeCustom];
  tile.frame=CGRectMake(margin+(idx%cols)*(tw+gap),y+(idx/cols)*(th+gap),tw,th);
  tile.backgroundColor=on?(darkTheme()?col(0x203448):col(0xe1f1ff)):cCard();
  tile.layer.cornerRadius=12;tile.layer.borderWidth=.5;tile.layer.borderColor=cStroke().CGColor;
  if(d){
   tile.tag=1000+(int)[self.devices indexOfObject:d];
   [tile addTarget:self action:@selector(tileTap:) forControlEvents:UIControlEventTouchUpInside];
  }else tile.enabled=NO;
  UIImageView *icon=[[UIImageView alloc]initWithImage:[self dashIcon:d ident:ident]];
  icon.frame=CGRectMake(12,10,26,26);[tile addSubview:icon];
  UILabel *nm=makeLabel(tile,CGRectMake(44,8,tw-54,34),name,13,cMuted());
  nm.numberOfLines=2;
  UILabel *val=makeLabel(tile,CGRectMake(12,48,tw-24,36),reading,17,[d.value isEqualToString:@"off"]?cInk():(on?cAccent():cInk()));
  val.font=[UIFont boldSystemFontOfSize:17];val.adjustsFontSizeToFitWidth=YES;val.minimumFontSize=10;val.numberOfLines=2;
  [scroll addSubview:tile];
  idx++;
 }
 return y+((idx+cols-1)/cols)*(th+gap);
}
-(CGFloat)renderDashList:(NSArray*)entries y:(CGFloat)y width:(CGFloat)width parent:(UIScrollView*)scroll{
 for(NSDictionary *entry in entries){
  NSString *ident=[entry objectForKey:@"id"];
  NSString *override=[entry objectForKey:@"name"];
  Device *d=[self deviceForID:ident];
  NSString *name=override.length?override:(d?d.nameKey:ident);
  NSString *reading=d?[self displayValue:d]:word(@"unavailable");
  UIButton *row=[UIButton buttonWithType:UIButtonTypeCustom];
  row.frame=CGRectMake(16,y,width-32,60);
  row.backgroundColor=cCard();row.layer.cornerRadius=10;row.layer.borderWidth=.5;row.layer.borderColor=cStroke().CGColor;
  if(d){
   row.tag=1000+(int)[self.devices indexOfObject:d];
   [row addTarget:self action:@selector(tileTap:) forControlEvents:UIControlEventTouchUpInside];
  }else row.enabled=NO;
  UIImageView *icon=[[UIImageView alloc]initWithImage:[self dashIcon:d ident:ident]];
  icon.frame=CGRectMake(12,16,26,26);icon.userInteractionEnabled=NO;[row addSubview:icon];
  UILabel *nm=makeLabel(row,CGRectMake(50,6,width-112,22),name,15,cInk());nm.userInteractionEnabled=NO;
  UILabel *val=makeLabel(row,CGRectMake(50,28,width-112,22),reading,14,cMuted());val.userInteractionEnabled=NO;val.adjustsFontSizeToFitWidth=YES;val.minimumFontSize=11;
  [scroll addSubview:row];
  y+=68;
 }
 return y;
}
-(CGFloat)renderDashText:(NSDictionary*)card y:(CGFloat)y width:(CGFloat)width parent:(UIScrollView*)scroll{
 NSString *text=[card objectForKey:@"text"];
 if(![text isKindOfClass:NSString.class]||!text.length)return y;
 if(text.length>900)text=[[text substringToIndex:900] stringByAppendingString:@"…"];
 text=[text stringByReplacingOccurrencesOfString:@"<br>" withString:@"\n"];
 text=[text stringByReplacingOccurrencesOfString:@"<br/>" withString:@"\n"];
 UIFont *font=[UIFont systemFontOfSize:15];
 CGSize size=[text sizeWithFont:font constrainedToSize:CGSizeMake(width-64,180) lineBreakMode:NSLineBreakByWordWrapping];
 CGFloat h=MAX(48,size.height+28);
 UIView *box=[[UIView alloc]initWithFrame:CGRectMake(16,y,width-32,h)];
 box.backgroundColor=cCard();box.layer.cornerRadius=12;box.layer.borderWidth=.5;box.layer.borderColor=cStroke().CGColor;
 UILabel *label=makeLabel(box,CGRectMake(14,12,width-60,h-24),text,15,cInk());
 label.font=font;label.numberOfLines=0;
 [scroll addSubview:box];
 return y+h+12;
}
-(void)renderDashboard:(UIScrollView*)scroll width:(CGFloat)width{
 NSDictionary *config=[self.dashboard objectForKey:@"config"];
 NSArray *views=[config isKindOfClass:[NSDictionary class]]?[config objectForKey:@"views"]:nil;
 if(![views isKindOfClass:[NSArray class]]||!views.count){
  makeLabel(scroll,CGRectMake(16,24,width-32,60),word(@"noDashCards"),15,cMuted());
  scroll.contentSize=CGSizeMake(width,120);return;
 }
 if(self.dashView<0||(NSUInteger)self.dashView>=views.count)self.dashView=0;
 NSDictionary *view=[views objectAtIndex:self.dashView];
 if(![view isKindOfClass:[NSDictionary class]])view=@{};
 CGFloat y=8;
 if(views.count>1){
  NSMutableArray *titles=[NSMutableArray array];
  for(NSDictionary *item in views){
   NSString *title=[item isKindOfClass:[NSDictionary class]]?[item objectForKey:@"title"]:nil;
   if(![title isKindOfClass:NSString.class]||!title.length)title=[NSString stringWithFormat:@"%lu",(unsigned long)titles.count+1];
   [titles addObject:title];
  }
  UISegmentedControl *seg=[[UISegmentedControl alloc]initWithItems:titles];
  seg.frame=CGRectMake(16,4,width-32,30);
  seg.selectedSegmentIndex=self.dashView;seg.tag=3101;
  [seg addTarget:self action:@selector(dashViewChanged:) forControlEvents:UIControlEventValueChanged];
  [scroll addSubview:seg];y=44;
 }
 NSMutableArray *cards=[NSMutableArray array];
 id rawCards=[view objectForKey:@"cards"];
 if([rawCards isKindOfClass:[NSArray class]])haNormalizeCards(rawCards,0,cards);
 id sections=[view objectForKey:@"sections"];
 if([sections isKindOfClass:[NSArray class]])for(id section in sections){
  if(![section isKindOfClass:[NSDictionary class]])continue;
  id sectionCards=[section objectForKey:@"cards"];
  if([sectionCards isKindOfClass:[NSArray class]])haNormalizeCards(sectionCards,1,cards);
 }
 if(!cards.count){
  makeLabel(scroll,CGRectMake(16,y+12,width-32,60),word(@"noDashCards"),15,cMuted());
  scroll.contentSize=CGSizeMake(width,y+100);return;
 }
 for(NSDictionary *card in cards){
  if([card isKindOfClass:[NSDictionary class]]&&[[card objectForKey:@"kind"] isEqual:@"text"]){
   y=[self renderDashText:card y:y width:width parent:scroll];continue;
  }
  NSString *title=[card objectForKey:@"title"];
  NSArray *entries=[card objectForKey:@"entries"];
  if(![title isKindOfClass:NSString.class])title=@"";
  if(![entries isKindOfClass:[NSArray class]]||!entries.count)continue;
  if(title.length){
   UILabel *label=makeLabel(scroll,CGRectMake(16,y,width-32,28),title,17,cInk());
   label.font=[UIFont boldSystemFontOfSize:17];label.adjustsFontSizeToFitWidth=YES;label.minimumFontSize=13;
   y+=30;
  }
  if(entries.count<=4)y=[self renderDashTiles:entries y:y width:width parent:scroll];
  else y=[self renderDashList:entries y:y width:width parent:scroll];
  y+=8;
 }
 scroll.contentSize=CGSizeMake(width,y+72);
}
-(NSString*)displayValue:(Device*)d{
 NSString *state=d.value;
 if([@[@"on",@"off",@"unavailable",@"unknown",@"closed",@"open"] containsObject:state])state=word(state);
 return d.detail.length?[NSString stringWithFormat:@"%@ %@",state,d.detail]:state;
}
-(void)tileTap:(UIButton*)b{
 int i=(int)b.tag-1000;
 if(i<0||i>=(int)self.devices.count) return;
 Device *d=[self.devices objectAtIndex:i];
 if(self.session.request||self.session.offline||self.session.invalid)return;
 self.alertOpen=YES;
 if(!d.toggleable){
  UIAlertView *a=[[UIAlertView alloc] initWithTitle:d.nameKey message:[self displayValue:d] delegate:self cancelButtonTitle:word(@"ok") otherButtonTitles:nil];
  [a show];
  return;
 }
 BOOL on=[d.value isEqualToString:@"on"];
 NSString *title=[NSString stringWithFormat:@"%@ %@",on?word(@"turnOff"):word(@"turnOn"),d.nameKey];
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

 }
}
-(void)openList{self.tabs.selectedIndex=1;}
-(UIViewController*)devicesView{
 UIViewController *vc=[[UIViewController alloc] init];
 vc.title=word(@"devicesTab");
 vc.view.frame=self.view.bounds;
 vc.view.backgroundColor=cBg();
 self.search=[[UISearchBar alloc] initWithFrame:CGRectMake(0,0,self.view.bounds.size.width,44)];
 self.search.delegate=self;self.search.tintColor=cCard();
 self.search.text=self.filter;
 self.sections=nil;
 self.search.placeholder=word(@"search");
 [vc.view addSubview:self.search];
 self.table=[[UITableView alloc] initWithFrame:CGRectMake(0,44,self.view.bounds.size.width,self.view.bounds.size.height-44) style:UITableViewStylePlain];
 self.table.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 self.table.delegate=self; self.table.dataSource=self;
 self.table.backgroundColor=cBg();self.table.rowHeight=64;self.table.separatorColor=cStroke();
 [vc.view addSubview:self.table];
 return vc;
}
-(void)groupDevices{
 NSMutableDictionary *groups=[NSMutableDictionary dictionary];
 NSMutableArray *out=[NSMutableArray array];
 for(Device *d in self.devices){
  NSString *room=self.session?(d.roomKey.length?d.roomKey:word(@"noRoom")):word(d.roomKey);
  NSString *name=d.deviceName.length?d.deviceName:(d.deviceID.length?d.nameKey:word(@"unbound"));
  NSString *hay=[NSString stringWithFormat:@"%@ %@ %@ %@",self.session?d.nameKey:d.nameKey,room,name,d.ident];
  if(self.filter.length&&[hay rangeOfString:self.filter options:NSCaseInsensitiveSearch].location==NSNotFound)continue;
  NSArray *key=@[room];
  NSMutableArray *items=[groups objectForKey:key];
  if(!items){
   items=[NSMutableArray array];[groups setObject:items forKey:key];
   NSString *title=room;
   [out addObject:@[title,items]];
  }
  [items addObject:d];
 }
 for(NSArray *section in out)[[section objectAtIndex:1] sortUsingComparator:^NSComparisonResult(Device *a,Device *b){
  NSComparisonResult r=[(a.deviceName?:a.nameKey) localizedCaseInsensitiveCompare:(b.deviceName?:b.nameKey)];
  return r==NSOrderedSame?[a.nameKey localizedCaseInsensitiveCompare:b.nameKey]:r;
 }];
 [out sortUsingComparator:^NSComparisonResult(NSArray *a,NSArray *b){
  return [[a objectAtIndex:0] localizedCaseInsensitiveCompare:[b objectAtIndex:0]];
 }];
 self.sections=out;
}
-(NSInteger)numberOfSectionsInTableView:(UITableView*)t{
 [self groupDevices];return self.sections.count;
}
-(CGFloat)tableView:(UITableView*)t heightForHeaderInSection:(NSInteger)s{return 36;}
-(UIView*)tableView:(UITableView*)t viewForHeaderInSection:(NSInteger)s{
 UIView *header=[[UIView alloc]initWithFrame:CGRectMake(0,0,t.bounds.size.width,36)];
 header.backgroundColor=cBg();
 makeLabel(header,CGRectMake(16,4,t.bounds.size.width-88,28),[[self.sections objectAtIndex:s] objectAtIndex:0],15,cMuted());
 makeLabel(header,CGRectMake(t.bounds.size.width-72,4,56,28),[NSString stringWithFormat:@"%lu",(unsigned long)[[self itemsAt:s] count]],14,cMuted()).textAlignment=NSTextAlignmentRight;
 return header;
}
-(NSArray*)itemsAt:(NSInteger)s{return [[self.sections objectAtIndex:s] objectAtIndex:1];}
-(NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s{return [self itemsAt:s].count;}
-(UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)ip{
 static NSString *cid=@"dev";
 UITableViewCell *cell=[t dequeueReusableCellWithIdentifier:cid];
 if(!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
 Device *d=[[self itemsAt:ip.section] objectAtIndex:ip.row];
 cell.imageView.image=deviceIcon(d);
 cell.textLabel.text=d.nameKey;cell.textLabel.font=[UIFont systemFontOfSize:16];
 cell.textLabel.adjustsFontSizeToFitWidth=YES;cell.textLabel.minimumFontSize=12;
 NSString *context=d.deviceName.length&&![d.deviceName isEqual:d.nameKey]?d.deviceName:d.kind;
 cell.detailTextLabel.text=[NSString stringWithFormat:@"%@  ·  %@",[self displayValue:d],context];
 cell.detailTextLabel.font=[UIFont systemFontOfSize:13];
 cell.backgroundColor=cCard();cell.contentView.backgroundColor=cCard();
 cell.backgroundView=[[UIView alloc]init];
 cell.backgroundView.backgroundColor=cCard();
 cell.textLabel.backgroundColor=cell.detailTextLabel.backgroundColor=UIColor.clearColor;
 cell.textLabel.textColor=cInk();
 cell.detailTextLabel.textColor=cMuted();
 NSMutableArray *favs=favorites();
 BOOL fav=[favs containsObject:d.ident];
 if(fav){
  UILabel *check=[[UILabel alloc]initWithFrame:CGRectMake(0,0,24,24)];
  check.text=@"✓";check.font=[UIFont systemFontOfSize:20];check.textColor=cAccent();
  check.textAlignment=NSTextAlignmentCenter;check.backgroundColor=UIColor.clearColor;
  cell.accessoryView=check;
 }else cell.accessoryView=nil;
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
-(void)closeLegal{
 [self dismissViewControllerAnimated:YES completion:nil];
}
-(void)openLegal{
 UIViewController *vc=[[UIViewController alloc] init];
 vc.title=word(@"about");
 vc.view.backgroundColor=cBg();
 UITextView *text=[[UITextView alloc] initWithFrame:CGRectMake(12,12,vc.view.bounds.size.width-24,vc.view.bounds.size.height-24)];
 text.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 text.editable=NO;text.backgroundColor=cBg();text.textColor=cInk();text.font=[UIFont systemFontOfSize:13];
 NSMutableString *body=[NSMutableString stringWithFormat:@"%@\n\n",word(@"legalHeader")];
 for(NSString *name in [NSArray arrayWithObjects:@"LICENSE-HAmini",@"THIRD-PARTY-NOTICES.txt",nil]){
  NSString *path=[[NSBundle mainBundle] pathForResource:[name stringByDeletingPathExtension] ofType:[name pathExtension]];
  NSString *part=path?[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL]:nil;
  if(part.length)[body appendFormat:@"\n\n--- %@ ---\n\n%@",name,part];
 }
 text.text=body;
 [vc.view addSubview:text];
 vc.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:word(@"back") style:UIBarButtonItemStyleBordered target:self action:@selector(closeLegal)];
 UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:vc];
 nav.modalPresentationStyle=UIModalPresentationFormSheet;
 [self presentViewController:nav animated:YES completion:nil];
}
-(UIViewController*)settingsView{
 UIViewController *vc=[[UIViewController alloc] init];
 vc.title=word(@"settings");
 vc.view.backgroundColor=cBg();
 CGFloat w=self.view.bounds.size.width/(hasStandby()?2:1);
 makeLabel(vc.view,CGRectMake(16,20,w-32,26),word(@"language"),18,cInk());
 UIButton *about=[UIButton buttonWithType:UIButtonTypeCustom];
 about.frame=CGRectMake(w-128,16,112,32);about.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin;
 [about setTitle:word(@"about") forState:UIControlStateNormal];
 [about setTitleColor:cAccent() forState:UIControlStateNormal];
 about.titleLabel.font=[UIFont systemFontOfSize:14];
 [about addTarget:self action:@selector(openLegal) forControlEvents:UIControlEventTouchUpInside];
 [vc.view addSubview:about];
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
 UIButton *imp=[UIButton buttonWithType:UIButtonTypeRoundedRect];
 imp.frame=CGRectMake(16,hasStandby()?414:216,w-32,50);
 [imp setTitle:word(self.dashboard?@"changeDashboard":@"importDashboard") forState:UIControlStateNormal];
 [imp addTarget:self action:@selector(openDashPicker) forControlEvents:UIControlEventTouchUpInside];
 [vc.view addSubview:imp];
 UIButton *reset=[UIButton buttonWithType:UIButtonTypeRoundedRect];
 reset.frame=CGRectMake(16,282,w-32,50);
 [reset setTitle:word(@"resetOnboarding") forState:UIControlStateNormal];
 [reset addTarget:self action:@selector(resetOnboarding) forControlEvents:UIControlEventTouchUpInside];
 [vc.view addSubview:reset];
 UIButton *logout=[UIButton buttonWithType:UIButtonTypeRoundedRect];
 logout.frame=CGRectMake(16,348,w-32,50);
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
-(NSString*)dashDataKey{return self.session?[@"dashboard:" stringByAppendingString:self.session.origin]:nil;}
-(NSString*)dashShowKey{return self.session?[@"showDash:" stringByAppendingString:self.session.origin]:nil;}
-(void)loadDashboardForSession{
 self.dashboard=nil;self.dashView=0;self.showDash=NO;
 NSData *data=[prefs() objectForKey:[self dashDataKey]];
 if(![data isKindOfClass:[NSData class]])return;
 id record=[NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
 if(![record isKindOfClass:[NSDictionary class]])return;
 id config=[record objectForKey:@"config"];
 NSArray *views=[config isKindOfClass:[NSDictionary class]]?[config objectForKey:@"views"]:nil;
 if(![views isKindOfClass:[NSArray class]]||!views.count)return;
 self.dashboard=record;
 self.showDash=[prefs() boolForKey:[self dashShowKey]];
}
-(void)saveImportedDashboard:(NSDictionary*)entry{
 NSDictionary *config=[entry objectForKey:@"config"];
 NSData *raw=config?[NSJSONSerialization dataWithJSONObject:config options:0 error:NULL]:nil;
 if(!raw||raw.length>2*1024*1024){
  [[[UIAlertView alloc]initWithTitle:word(@"importDashboard") message:word(@"importTooLarge") delegate:nil cancelButtonTitle:word(@"ok") otherButtonTitles:nil] show];return;
 }
 NSDictionary *record=@{@"title":[entry objectForKey:@"title"]?:@"",@"path":[entry objectForKey:@"path"]?:[NSNull null],@"config":config};
 NSData *data=[NSJSONSerialization dataWithJSONObject:record options:0 error:NULL];
 if(!data){return;}
 [prefs() setObject:data forKey:[self dashDataKey]];
 [prefs() setBool:YES forKey:[self dashShowKey]];
 [prefs() synchronize];
 self.dashboard=record;self.dashView=0;self.showDash=YES;
 [self rebuildTabs];
}
-(void)openDashPicker{
 if(!self.session)return;
 DashPicker *picker=[DashPicker new];
 picker.session=self.session;
 UINavigationController *nav=[[UINavigationController alloc]initWithRootViewController:picker];
 nav.modalPresentationStyle=UIModalPresentationFormSheet;
 nav.navigationBar.tintColor=col(0x0965ad);
 __weak Root *weakSelf=self;__weak UINavigationController *weakNav=nav;
 picker.picked=^(NSDictionary *entry){
  Root *me=weakSelf;if(!me)return;
  [weakNav dismissViewControllerAnimated:YES completion:^{[me saveImportedDashboard:entry];}];
 };
 [self presentViewController:nav animated:YES completion:nil];
}
-(void)resetOnboarding{
 NSString *dashKey=[self dashDataKey],*showKey=[self dashShowKey];
 if(self.session.active&&!forgetSession()){
  [[[UIAlertView alloc]initWithTitle:@"Keychain" message:word(@"storageError") delegate:nil cancelButtonTitle:word(@"ok") otherButtonTitles:nil] show];return;
 }
 [prefs() removeObjectForKey:@"liveLogin"];
 if(dashKey)[prefs() removeObjectForKey:dashKey];
 if(showKey)[prefs() removeObjectForKey:showKey];
 self.dashboard=nil;self.showDash=NO;self.dashView=0;
 [self.session clear];self.session.loaded=nil;self.session=nil;liveKey=nil;
 self.devices=[NSMutableArray array];
 [prefs() setBool:NO forKey:@"onboarded"];
 [prefs() synchronize];
 [self showOnboarding];
}
-(void)logout{
 [self resetOnboarding];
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
 self.devices=[NSMutableArray array];
 if(![prefs() boolForKey:@"liveLogin"])[prefs() setBool:NO forKey:@"onboarded"];
 else{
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
 [self loadDashboardForSession];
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
 [b setTitleColor:sel?(darkTheme()?col(0x111419):[UIColor whiteColor]):cAccent() forState:UIControlStateNormal];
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
 for(int i=0;i<4;i++){
  UIView *line=[[UIView alloc]initWithFrame:CGRectMake(20+i*(w-32)/4,76,(w-64)/4,4)];
  line.backgroundColor=i<=self.step?cAccent():cStroke();line.layer.cornerRadius=2;[self.view addSubview:line];
 }
 NSArray *titles=[NSArray arrayWithObjects:word(@"chooseLanguage"),word(@"appearance"),word(@"connection"),word(@"yourDevices"),nil];
 makeLabel(self.view,CGRectMake(20,100,w-40,40),[titles objectAtIndex:self.step],26,cInk()).font=[UIFont boldSystemFontOfSize:26];
 if(self.step==0){
  [self bigButton:word(@"langLocal") frame:CGRectMake(20,170,w-40,64) action:@selector(pickLocal) selected:![langCode() isEqualToString:@"en"]];
  [self bigButton:@"English" frame:CGRectMake(20,250,w-40,64) action:@selector(pickEnglish) selected:[langCode() isEqualToString:@"en"]];
 }else if(self.step==1){
  UIButton *light=[self bigButton:word(@"light") frame:CGRectMake(20,170,(w-52)/2,150) action:@selector(pickLight) selected:!darkTheme()];
  light.backgroundColor=col(0xffffff);[light setTitleColor:col(0x192230) forState:0];
  makeLabel(light,CGRectMake(12,20,light.bounds.size.width-24,40),@"14:35",26,col(0x192230)).textAlignment=NSTextAlignmentCenter;
  makeLabel(light,CGRectMake(12,80,light.bounds.size.width-24,30),word(@"home"),18,col(0x526072)).textAlignment=NSTextAlignmentCenter;
  UIButton *dark=[self bigButton:word(@"dark") frame:CGRectMake(32+(w-52)/2,170,(w-52)/2,150) action:@selector(pickDark) selected:darkTheme()];
  dark.backgroundColor=col(0x111419);[dark setTitleColor:UIColor.whiteColor forState:0];
  light.layer.borderWidth=darkTheme()?1:3;dark.layer.borderWidth=darkTheme()?3:1;
  (darkTheme()?dark:light).layer.borderColor=cAccent().CGColor;
  makeLabel(dark,CGRectMake(12,20,dark.bounds.size.width-24,40),@"14:35",26,col(0xf6f8fc)).textAlignment=NSTextAlignmentCenter;
  makeLabel(dark,CGRectMake(12,80,dark.bounds.size.width-24,30),word(@"home"),18,col(0xb0b9c6)).textAlignment=NSTextAlignmentCenter;
 }else if(self.step==2){
  [self bigButton:@"Home Assistant" frame:CGRectMake(20,154,w-40,56) action:@selector(connectHA) selected:YES];
  makeLabel(self.view,CGRectMake(20,224,w-40,40),word(@"authHint"),14,cMuted()).adjustsFontSizeToFitWidth=YES;
 }else{
  NSMutableArray *favs=favorites();
  UIScrollView *sv=[[UIScrollView alloc] initWithFrame:CGRectMake(0,150,w,self.view.bounds.size.height-280)];
  sv.autoresizingMask=UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:sv];
  NSArray *all=self.root.devices;
  for(int i=0;i<(int)all.count;i++){
   Device *d=[all objectAtIndex:i];
   BOOL on=[favs containsObject:d.ident];
   UIButton *b=[self bigButton:[NSString stringWithFormat:@"%@ %@",on?@"✓":@"+",d.nameKey] frame:CGRectMake(20,i*60,w-40,50) action:@selector(toggleDevice:) selected:on];
   b.titleLabel.adjustsFontSizeToFitWidth=YES;b.titleLabel.font=[UIFont systemFontOfSize:15];b.tag=i;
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
  [root loadDashboardForSession];
  liveKey=[@"favorites:" stringByAppendingString:client.origin];
  [client dismissViewControllerAnimated:YES completion:^{[wizard next];}];
 };
 [self presentViewController:login animated:YES completion:nil];
}
-(void)backStep{
 if(self.step==3&&self.root.session){
  [self.root.session clear];self.root.session.loaded=nil;self.root.session=nil;liveKey=nil;
  self.root.dashboard=nil;self.root.showDash=NO;self.root.devices=[NSMutableArray array];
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
