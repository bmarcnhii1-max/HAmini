#pragma once
#include <string.h>
static inline int daytime(int m,int day,int night){
 return day<night?(m>=day&&m<night):(m>=day||m<night);
}
static inline int canSwitch(const char *domain,const char *state,double age){
 return domain&&state&&age>=0&&age<15&&(!strcmp(state,"on")||!strcmp(state,"off"))&&
  (!strcmp(domain,"switch")||!strcmp(domain,"light")||!strcmp(domain,"fan"));
}
static inline int columns(int width){return width>=700?3:2;}
static inline int standbyAllowed(int idiom){return idiom==1;}
static inline double dimLevel(double original,int percent){
 return original<percent/100.0?original:percent/100.0;
}
static inline int shiftSlot(unsigned seconds){return (seconds/300)%4;}
