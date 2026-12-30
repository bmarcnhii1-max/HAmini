#pragma once
#include <string.h>
static inline int daytime(int m,int day,int night){
 return day<night?(m>=day&&m<night):(m>=day||m<night);
}
static inline int canSwitch(const char *domain,const char *state,double age){
 return domain&&state&&age>=0&&age<15&&(!strcmp(state,"on")||!strcmp(state,"off"))&&
  (!strcmp(domain,"switch")||!strcmp(domain,"light")||!strcmp(domain,"fan")||!strcmp(domain,"input_boolean"));
}
static inline int localIPv4(const char *s){
 int v[4]={0};
 for(int i=0;i<4;i++){
  if(!s||*s<'0'||*s>'9'||(*s=='0'&&s[1]>='0'&&s[1]<='9'))return 0;
  while(*s>='0'&&*s<='9'){
   v[i]=v[i]*10+*s++-'0';
   if(v[i]>255)return 0;
  }
  if(i<3&&*s++!='.')return 0;
 }
 return !*s&&(v[0]==10||v[0]==127||(v[0]==172&&v[1]>=16&&v[1]<=31)||(v[0]==192&&v[1]==168));
}
static inline int columns(int width){return width>=700?3:2;}
static inline int standbyAllowed(int idiom){return idiom==1;}
static inline double dimLevel(double original,int percent){
 return original<percent/100.0?original:percent/100.0;
}
static inline int shiftSlot(unsigned seconds){return (seconds/300)%4;}
