#include <assert.h>
#include "../src/Core.h"
int main(void){
 assert(daytime(480,480,1320)&&!daytime(1320,480,1320));
 assert(daytime(30,1380,120)&&!daytime(120,1380,120));
 assert(!canSwitch("sensor","on",2)&&canSwitch("light","off",1));
 assert(!canSwitch("switch","unknown",1)&&!canSwitch("switch","on",16));
 assert(!canSwitch("lock","off",0)&&!canSwitch("switch",NULL,0));
 assert(columns(320)==2&&columns(1024)==3);
}
