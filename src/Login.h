#import "../build/YKWebView.h"
#include <dlfcn.h>

static NSString *encodeField(NSString *value){
 return CFBridgingRelease(CFURLCreateStringByAddingPercentEscapes(NULL,(__bridge CFStringRef)value,NULL,CFSTR("!*'();:@&=+$,/?%#[]"),kCFStringEncodingUTF8));
}
static NSString *originFor(NSString *input){
 NSURL *url=[NSURL URLWithString:[input stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]];
 if(!url.host.length||url.user||url.password||url.query||url.fragment||url.parameterString)return nil;
 if(![url.scheme.lowercaseString isEqual:@"https"]&&
    !([url.scheme.lowercaseString isEqual:@"http"]&&localIPv4(url.host.UTF8String)))return nil;
 if(url.path.length&&![url.path isEqual:@"/"])return nil;
 if(url.port&&(url.port.intValue<1||url.port.intValue>65535))return nil;
 NSString *host=url.host.lowercaseString;
 if([host rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789.-"] invertedSet]].location!=NSNotFound)return nil;
 return [NSString stringWithFormat:@"%@://%@%@/",url.scheme.lowercaseString,host,url.port? [@":" stringByAppendingString:url.port.stringValue]:@""];
}
static NSString *field(NSURL *url,NSString *name){
 NSString *result=nil;
 for(NSString *pair in [url.query componentsSeparatedByString:@"&"]){
  if(![pair hasPrefix:[name stringByAppendingString:@"="]])continue;
  if(result)return nil;
  result=[[pair substringFromIndex:name.length+1] stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
 }
 return result;
}
@interface Login : UIViewController <YKWebViewDelegate,NSURLConnectionDataDelegate,UITextFieldDelegate,UIAlertViewDelegate>
@property(nonatomic,strong) UITextField *address,*secret;
@property(nonatomic,strong) YKWebView *page;
@property(nonatomic,strong) NSURLConnection *request;
@property(nonatomic,strong) NSMutableData *bytes;
@property(nonatomic,copy) NSString *origin,*nonce,*bearer;
@property(nonatomic,strong) UILabel *status;
@property(nonatomic,copy) void (^loaded)(NSMutableArray *);
@property(nonatomic,strong) Device *command;
@property(nonatomic,strong) NSDate *updated;
@end

@implementation Login
-(BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)o{
 return UI_USER_INTERFACE_IDIOM()==UIUserInterfaceIdiomPad?UIInterfaceOrientationIsLandscape(o):o==UIInterfaceOrientationPortrait;
}
-(void)viewDidLoad{
 [super viewDidLoad];
 self.view.backgroundColor=cBg();
 CGFloat w=self.view.bounds.size.width;
 self.status=makeLabel(self.view,CGRectMake(102,4,w-110,40),@"Home Assistant",15,cInk());
 self.status.autoresizingMask=UIViewAutoresizingFlexibleWidth;
 NSArray *titles=@[word(@"back"),word(@"passwordLogin"),word(@"token")];
 for(int i=0;i<3;i++){
  UIButton *b=[UIButton buttonWithType:UIButtonTypeRoundedRect];
  b.frame=i?CGRectMake(16,166+(i-1)*60,w-32,48):CGRectMake(6,2,90,44);
  if(i)b.autoresizingMask=UIViewAutoresizingFlexibleWidth;
  [b setTitle:[titles objectAtIndex:i] forState:0];
  b.tag=i;
  [b addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];
  [self.view addSubview:b];
 }
 for(int i=0;i<2;i++){
  UITextField *f=[[UITextField alloc]initWithFrame:CGRectMake(16,54+54*i,w-32,44)];
  f.autoresizingMask=UIViewAutoresizingFlexibleWidth;
  f.borderStyle=UITextBorderStyleRoundedRect;
  f.contentVerticalAlignment=UIControlContentVerticalAlignmentCenter;
  f.autocorrectionType=UITextAutocorrectionTypeNo;
  f.autocapitalizationType=UITextAutocapitalizationTypeNone;
  f.delegate=self;
  f.placeholder=i?word(@"token"):@"https://home.example.org";
  if(i){self.secret=f;f.secureTextEntry=YES;}
  else{self.address=f;f.keyboardType=UIKeyboardTypeURL;}
  [self.view addSubview:f];
 }
}
-(BOOL)textFieldShouldReturn:(UITextField*)f{[f resignFirstResponder];return YES;}
-(void)clear{
 // Chromium can still be dispatching a navigation callback on this stack.
 YKWebView *closing=self.page;
 closing.delegate=nil;
 self.page=nil;
 if(closing)dispatch_async(dispatch_get_main_queue(),^{
  [closing stopLoading];[closing removeFromSuperview];
 });
 [self.request cancel];self.request=nil;self.bytes=nil;
 self.nonce=nil;self.bearer=nil;self.secret.text=@"";
 self.address.enabled=YES;self.secret.enabled=YES;
}
-(void)fail{
 if(self.updated){
  [self.request cancel];self.request=nil;self.bytes=nil;self.command=nil;
  [[[UIAlertView alloc]initWithTitle:word(@"loginError") message:self.origin delegate:nil cancelButtonTitle:word(@"ok") otherButtonTitles:nil] show];
  return;
 }
 [self clear];self.status.text=word(@"loginError");
}
-(void)choose:(UIButton*)b{
 [self.view endEditing:YES];
 if(!b.tag){[self clear];[self dismissViewControllerAnimated:YES completion:nil];return;}
 if(self.request||self.page)return;
 self.origin=originFor(self.address.text);
 if(!self.origin){self.status.text=@"HTTPS · https://home.example.org";return;}
 self.status.text=self.origin;
 self.address.enabled=NO;self.secret.enabled=NO;
 if([self.origin hasPrefix:@"http:"]){
  UIAlertView *a=[[UIAlertView alloc]initWithTitle:self.origin message:word(@"httpWarning") delegate:self cancelButtonTitle:word(@"cancel") otherButtonTitles:word(@"confirm"),nil];
  a.tag=b.tag;[a show];return;
 }
 [self begin:b.tag];
}
-(void)alertView:(UIAlertView*)a clickedButtonAtIndex:(NSInteger)i{
 if(i==1)[self begin:a.tag];else [self clear];
}
-(void)begin:(NSInteger)method{
 if(method==2){
  NSString *token=self.secret.text;
  if(!token.length||[token rangeOfCharacterFromSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].location!=NSNotFound){[self fail];return;}
  self.bearer=token;self.secret.text=@"";
  [self fetch:nil];return;
 }
 self.secret.text=@"";
 static void *engine;
 // Eager binding resolves unused video APIs absent on iOS 6 (CVPixelBufferPoolFlush).
 if(!engine)engine=dlopen([[NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"Frameworks/libyoko.dylib"] fileSystemRepresentation],RTLD_LAZY|RTLD_LOCAL);
 Class browser=NSClassFromString(@"YKWebView");
 if(!engine||!browser||![browser startEngine]){[self fail];return;}
 unsigned char random[24];
 if(SecRandomCopyBytes(kSecRandomDefault,sizeof random,random)){[self fail];return;}
 NSMutableString *state=[NSMutableString string];
 for(int i=0;i<24;i++)[state appendFormat:@"%02x",random[i]];
 self.nonce=state;
 NSString *url=[NSString stringWithFormat:@"%@/auth/authorize?response_type=code&client_id=%@&redirect_uri=%@&state=%@",[self.origin substringToIndex:self.origin.length-1],encodeField(self.origin),encodeField([self.origin stringByAppendingString:@"robots.txt"]),state];
 self.page=[[browser alloc]initWithFrame:CGRectMake(0,48,self.view.bounds.size.width,self.view.bounds.size.height-48)];
 self.page.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 self.page.delegate=self;
 [self.view addSubview:self.page];
 if(![self.page loadURL:[NSURL URLWithString:url]])[self fail];
}
-(void)yokoView:(YKWebView*)view finishedURL:(NSURL*)url title:(NSString*)title{
 if(view!=self.page||!self.nonce)return;
 if(![url.absoluteString hasPrefix:self.origin]){[self fail];return;}
 if(![url.path isEqual:@"/robots.txt"])return;
 NSString *code=field(url,@"code");
 if(!code.length||![field(url,@"state") isEqual:self.nonce]){[self fail];return;}
 [self clear];self.address.enabled=NO;self.secret.enabled=NO;
 [self fetch:[NSString stringWithFormat:@"grant_type=authorization_code&client_id=%@&code=%@",encodeField(self.origin),encodeField(code)]];
}
-(void)yokoViewFailed:(YKWebView*)view{if(view==self.page)[self fail];}
-(void)yokoView:(YKWebView*)view receivedMessage:(NSString*)message fromURL:(NSURL*)url{}
-(void)fetch:(NSString*)form{
 if(self.request)return;
 NSString *path=form?@"/auth/token":@"/api/states";
 if(self.command)path=[NSString stringWithFormat:@"/api/services/%@/%@",self.command.kind,[self.command.value isEqual:@"on"]?@"turn_off":@"turn_on"];
 NSURL *url=[NSURL URLWithString:path relativeToURL:[NSURL URLWithString:self.origin]];
 NSMutableURLRequest *r=[NSMutableURLRequest requestWithURL:url.absoluteURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:25];
 r.HTTPShouldHandleCookies=NO;
 if(form){
  r.HTTPMethod=@"POST";r.HTTPBody=[form dataUsingEncoding:NSUTF8StringEncoding];
  [r setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
 }else [r setValue:[@"Bearer " stringByAppendingString:self.bearer] forHTTPHeaderField:@"Authorization"];
 if(self.command){
  r.HTTPMethod=@"POST";
  [r setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
  r.HTTPBody=[NSJSONSerialization dataWithJSONObject:@{@"entity_id":self.command.ident} options:0 error:NULL];
 }
 self.bytes=[NSMutableData data];
 self.request=[[NSURLConnection alloc]initWithRequest:r delegate:self startImmediately:NO];
 if(self.request)[self.request start];else [self fail];
}
-(NSURLRequest*)connection:(NSURLConnection*)c willSendRequest:(NSURLRequest*)r redirectResponse:(NSURLResponse*)response{
 if(response){[self fail];return nil;}return r;
}
-(NSCachedURLResponse*)connection:(NSURLConnection*)c willCacheResponse:(NSCachedURLResponse*)r{return nil;}
-(void)connection:(NSURLConnection*)c didReceiveResponse:(NSURLResponse*)r{
 if(c==self.request&&[(NSHTTPURLResponse*)r statusCode]!=200)[self fail];
}
-(void)connection:(NSURLConnection*)c didReceiveData:(NSData*)data{
 if(c!=self.request)return;
 if(self.bytes.length+data.length>8*1024*1024){[self fail];return;}
 [self.bytes appendData:data];
}
-(void)connection:(NSURLConnection*)c didFailWithError:(NSError*)e{if(c==self.request)[self fail];}
-(void)connectionDidFinishLoading:(NSURLConnection*)c{
 if(c!=self.request)return;
 id json=[NSJSONSerialization JSONObjectWithData:self.bytes options:0 error:NULL];
 self.request=nil;self.bytes=nil;
 if(!self.bearer&&[json isKindOfClass:NSDictionary.class]){
  id token=[json objectForKey:@"access_token"];
  if([token isKindOfClass:NSString.class]&&[token length]){
   self.bearer=token;[self fetch:nil];return;
  }
 }else if(self.bearer&&[json isKindOfClass:NSArray.class]){
  if(self.command){self.command=nil;[self fetch:nil];return;}
  NSMutableArray *rows=[NSMutableArray array];
  for(id item in json){
   if(![item isKindOfClass:NSDictionary.class])continue;
   id ident=[item objectForKey:@"entity_id"];
   if(![ident isKindOfClass:NSString.class]||![ident length])continue;
   id attr=[item objectForKey:@"attributes"];
   if(![attr isKindOfClass:NSDictionary.class])attr=nil;
   id name=[attr objectForKey:@"friendly_name"];
   if(![name isKindOfClass:NSString.class])name=ident;
   NSArray *parts=[ident componentsSeparatedByString:@"."];
   id value=[item objectForKey:@"state"],unit=[attr objectForKey:@"unit_of_measurement"];
   if(parts.count!=2||![value isKindOfClass:NSString.class])continue;
   Device *d=[Device new];d.ident=ident;d.kind=[parts objectAtIndex:0];
   d.nameKey=name;d.roomKey=ident;d.value=value;
   d.detail=[unit isKindOfClass:NSString.class]?unit:@"";
   d.toggleable=canSwitch(d.kind.UTF8String,d.value.UTF8String,0);
   [rows addObject:d];
  }
  self.updated=[NSDate date];
  if(self.loaded)self.loaded(rows);
  return;
 }
 [self fail];
}
@end
