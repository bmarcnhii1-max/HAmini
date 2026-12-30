#include <assert.h>
#include "../src/Core.h"
int main(void){
 assert(canSwitch("input_boolean","off",0));
 assert(localIPv4("127.0.0.1")&&localIPv4("10.0.2.2")&&localIPv4("172.31.0.1"));
 assert(!localIPv4("172.32.0.1")&&!localIPv4("010.0.0.1")&&!localIPv4("10.1.1.1.example")&&!localIPv4("10.256.0.1"));
 assert(daytime(480,480,1320)&&!daytime(1320,480,1320));
 assert(daytime(30,1380,120)&&!daytime(120,1380,120));
 assert(!canSwitch("sensor","on",2)&&canSwitch("light","off",1));
 assert(!canSwitch("switch","unknown",1)&&!canSwitch("switch","on",16));
 assert(!canSwitch("lock","off",0)&&!canSwitch("switch",NULL,0));
 assert(columns(320)==2&&columns(1024)==3);
 assert(!standbyAllowed(0)&&standbyAllowed(1));
 assert(dimLevel(.8,18)==.18&&dimLevel(.02,5)==.02);
 assert(shiftSlot(299)==0&&shiftSlot(300)==1&&shiftSlot(1200)==0);
}
