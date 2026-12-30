#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "Core.h"

static NSUserDefaults *prefs(void){return NSUserDefaults.standardUserDefaults;}
static NSString *word(NSString *key){
 static NSDictionary *words;
 if(!words){
  NSData *d=[NSData dataWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"local" ofType:@"json"]];
  words=[NSJSONSerialization JSONObjectWithData:d options:0 error:NULL];
 }
 return [words objectForKey:key]?:key;
}
@interface Panel:UIViewController
@end
@implementation Panel
-(BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)o{
 return UI_USER_INTERFACE_IDIOM()==UIUserInterfaceIdiomPad?UIInterfaceOrientationIsLandscape(o):o==UIInterfaceOrientationPortrait;
}
-(void)viewDidLoad{
 [super viewDidLoad];
 self.view.backgroundColor=UIColor.whiteColor;
 UIButton *b=[UIButton buttonWithType:UIButtonTypeRoundedRect];
 b.frame=CGRectMake(20,100,280,70);
 [b setTitle:[prefs() boolForKey:@"english"]?@"English":word(@"choose") forState:0];
 [b addTarget:self action:@selector(english:) forControlEvents:UIControlEventTouchUpInside];
 [self.view addSubview:b];
}
-(void)english:(UIButton *)b{
 [prefs() setBool:YES forKey:@"english"];[prefs() synchronize];[b setTitle:@"English" forState:0];
}
@end
@interface App:UIResponder<UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation App
-(BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)opts{
 self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];
 self.window.rootViewController=[Panel new];
 [self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){
 @autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass([App class]));}
}
