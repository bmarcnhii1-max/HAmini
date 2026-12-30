// Login methods. The delegate runs on the main queue alongside the REST client.
-(void)closeSocket{
 NSDictionary *pending=self.wsPending;
 self.wsPending=nil;self.wsMessages=nil;self.wsReady=NO;
 self.socket.delegate=nil;
 [self.socket close];self.socket=nil;self.registries=nil;
 self.registryMap=nil;self.extras=nil;
 for(NSNumber *key in pending){
  void (^done)(id,NSString*)=[pending objectForKey:key];
  done(nil,word(@"wsUnavailable"));
 }
}
-(void)startSocketForce:(BOOL)force{
 if(!self.bearer)return;
 if(self.socket&&self.socket.readyState<=SR_OPEN)return;
 if(self.socket){
  self.socket.delegate=nil;[self.socket close];self.socket=nil;
 }
 if(!force&&self.attempt&&self.attempt.timeIntervalSinceNow > -30)return;
 self.attempt=[NSDate date];
 NSString *url=[NSString stringWithFormat:@"ws%@api/websocket",[self.origin substringFromIndex:4]];
 self.socket=[[SRWebSocket alloc]initWithURL:[NSURL URLWithString:url]];
 self.socket.delegate=self;[self.socket open];
}
-(void)startSocket{
 [self startSocketForce:NO];
}
-(void)wsCommand:(NSString*)type params:(NSDictionary*)params completion:(void (^)(id,NSString*))completion{
 if(!self.wsPending)self.wsPending=[NSMutableDictionary dictionary];
 if(!self.wsMessages)self.wsMessages=[NSMutableDictionary dictionary];
 if(self.wsCounter<20)self.wsCounter=20;
 NSNumber *key=[NSNumber numberWithInteger:self.wsCounter++];
 NSMutableDictionary *msg=params?[params mutableCopy]:[NSMutableDictionary dictionary];
 [msg setObject:type forKey:@"type"];[msg setObject:key forKey:@"id"];
 [self.wsPending setObject:[completion copy] forKey:key];
 [self.wsMessages setObject:msg forKey:key];
 if(self.wsReady&&self.socket.readyState==SR_OPEN)[self sendJSON:msg];
 else [self startSocketForce:YES];
}
-(void)listDashboards:(void (^)(NSArray*,NSString*))done{
 [self wsCommand:@"lovelace/dashboards/list" params:nil completion:^(id result,NSString *error){
  if(error||![result isKindOfClass:NSArray.class]){if(done)done(nil,error?:word(@"importError"));return;}
  NSMutableArray *rows=[NSMutableArray arrayWithObject:@{@"title":word(@"overview"),@"path":[NSNull null],@"detail":word(@"haDefault")}];
  for(id item in result){
   if(![item isKindOfClass:NSDictionary.class])continue;
   id path=[item objectForKey:@"url_path"],title=[item objectForKey:@"title"];
   if(![path isKindOfClass:NSString.class]||![path length])continue;
   if([title isKindOfClass:NSString.class]&&[title length])[rows addObject:@{@"title":title,@"path":path,@"detail":path}];
   else [rows addObject:@{@"title":path,@"path":path,@"detail":path}];
  }
  if(done)done(rows,nil);
 }];
}
-(void)loadDashboard:(id)path completion:(void (^)(NSDictionary*,NSString*))done{
 NSMutableDictionary *params=[NSMutableDictionary dictionaryWithObject:@NO forKey:@"force"];
 if(path&&path!=[NSNull null])[params setObject:path forKey:@"url_path"];
 [self wsCommand:@"lovelace/config" params:params completion:^(id result,NSString *error){
  if(error||![result isKindOfClass:NSDictionary.class]||![[result objectForKey:@"views"] isKindOfClass:NSArray.class]){
   if(done)done(nil,error?:word(@"importError"));return;
  }
  NSArray *views=[result objectForKey:@"views"];
  if(!views.count){if(done)done(nil,word(@"importError"));return;}
  if(done)done(result,nil);
 }];
}
-(void)sendJSON:(NSDictionary*)message{
 if(self.socket.readyState!=SR_OPEN)return;
 NSData *data=[NSJSONSerialization dataWithJSONObject:message options:0 error:NULL];
 if(data)[self.socket send:[[NSString alloc]initWithData:data encoding:NSUTF8StringEncoding]];
}
-(NSString*)text:(id)value{
 return [value isKindOfClass:NSString.class]&&[value length]?value:nil;
}
-(void)mergeRegistries{
 NSMutableDictionary *rooms=[NSMutableDictionary dictionary],*devices=[NSMutableDictionary dictionary],*map=[NSMutableDictionary dictionary];
 NSMutableArray *extras=[NSMutableArray array];
 NSMutableSet *linked=[NSMutableSet set];
 for(int i=1;i<=3;i++){
  for(id row in [self.registries objectForKey:@(i)]){
   if(![row isKindOfClass:NSDictionary.class])continue;
   NSString *room=[self text:[row objectForKey:@"area_id"]];
   NSString *name=[self text:[row objectForKey:@"name"]];
   if(i==1){if(room&&name)[rooms setObject:name forKey:room];continue;}
   if(i==2){
    NSString *key=[self text:[row objectForKey:@"id"]];
    if(key)[devices setObject:row forKey:key];continue;
   }
   NSString *ident=[self text:[row objectForKey:@"entity_id"]];
   if(!ident)continue;
   NSString *key=[self text:[row objectForKey:@"device_id"]]?:@"";
   NSDictionary *dev=[devices objectForKey:key];
   if(dev)[linked addObject:key];
   NSString *label=[self text:[dev objectForKey:@"name_by_user"]]?:[self text:[dev objectForKey:@"name"]]?:@"";
   NSString *area=[rooms objectForKey:room?:[self text:[dev objectForKey:@"area_id"]]?:@""]?:@"";
   [map setObject:@[ident,key,label,area] forKey:ident];
   Device *d=[Device new];d.ident=ident;d.deviceID=key;d.deviceName=label;d.roomKey=area;
   d.nameKey=name?:[self text:[row objectForKey:@"original_name"]]?:ident;
   d.kind=[[ident componentsSeparatedByString:@"."] objectAtIndex:0];d.value=@"unavailable";d.detail=@"";
   [extras addObject:d];
  }
 }
 for(NSString *key in devices){
  if([linked containsObject:key])continue;
  NSDictionary *dev=[devices objectForKey:key];
  Device *d=[Device new];d.ident=[@"device:" stringByAppendingString:key];d.deviceID=key;
  d.nameKey=[self text:[dev objectForKey:@"name_by_user"]]?:[self text:[dev objectForKey:@"name"]]?:key;
  d.deviceName=d.nameKey;d.roomKey=[rooms objectForKey:[self text:[dev objectForKey:@"area_id"]]?:@""]?:@"";
  d.kind=@"device";d.value=@"unavailable";d.detail=@"";
  [extras addObject:d];
 }
 self.registryMap=map;self.extras=extras;self.changed=YES;
}
-(void)webSocket:(SRWebSocket*)socket didReceiveMessage:(id)message{
 if(socket!=self.socket||![message isKindOfClass:NSString.class]||[message length]>8388608)return;
 id packet=[NSJSONSerialization JSONObjectWithData:[message dataUsingEncoding:NSUTF8StringEncoding] options:0 error:NULL];
 if(![packet isKindOfClass:NSDictionary.class])return;
 NSString *type=[packet objectForKey:@"type"];
 if([type isEqual:@"auth_required"]&&self.bearer){
  [self sendJSON:@{@"type":@"auth",@"access_token":self.bearer}];
 }else if([type isEqual:@"auth_ok"]){
  self.wsReady=YES;
  self.registries=[NSMutableDictionary dictionary];
  int index=1;
  for(NSString *kind in @[@"config/area_registry/list",@"config/device_registry/list",@"config/entity_registry/list"])
   [self sendJSON:@{@"id":@(index++),@"type":kind}];
  for(NSString *event in @[@"state_changed",@"area_registry_updated",@"device_registry_updated",@"entity_registry_updated"])
   [self sendJSON:@{@"id":@(index++),@"type":@"subscribe_events",@"event_type":event}];
  for(NSDictionary *message in [self.wsMessages allValues])[self sendJSON:message];
 }else if([type isEqual:@"result"]){
  id key=[packet objectForKey:@"id"],result=[packet objectForKey:@"result"];
  if(![key isKindOfClass:NSNumber.class])return;
  if([key intValue]>=20){
   void (^done)(id,NSString*)=[self.wsPending objectForKey:key];
   [self.wsPending removeObjectForKey:key];[self.wsMessages removeObjectForKey:key];
   if(!done)return;
   NSString *error=nil;
   if(![[packet objectForKey:@"success"] boolValue]){
    id detail=[packet objectForKey:@"error"];
    id message=[detail isKindOfClass:NSDictionary.class]?[detail objectForKey:@"message"]:detail;
    error=[message isKindOfClass:NSString.class]?message:word(@"importError");
   }
   dispatch_async(dispatch_get_main_queue(),^{done(error?nil:result,error);});
   return;
  }
  if([key intValue]<1||[key intValue]>3||![result isKindOfClass:NSArray.class])return;
  [self.registries setObject:result forKey:key];
  if(self.registries.count==3)[self mergeRegistries];
 }else if([type isEqual:@"event"]){
  self.changed=YES;
  if(![[packet objectForKey:@"id"] isEqual:@4]){
   [self closeSocket];self.attempt=nil;self.catalogAttempt=nil;
  }
 }else if([type isEqual:@"auth_invalid"])[self closeSocket];
}
-(void)webSocket:(SRWebSocket*)socket didFailWithError:(NSError*)error{
 if(socket==self.socket)[self closeSocket];
}
-(void)webSocket:(SRWebSocket*)socket didCloseWithCode:(NSInteger)code reason:(NSString*)reason wasClean:(BOOL)clean{
 if(socket==self.socket)[self closeSocket];
}
