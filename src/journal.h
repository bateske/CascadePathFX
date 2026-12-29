#include <stddef.h>
// Use the idle framebuffer as scratch space during a checkpoint.
struct Save {uint16_t seq;Journal state;uint16_t crc;};
static_assert(sizeof(Save)<256,"save must fit a NOR page");
static uint8_t slot;
static uint16_t seq;
static uint16_t checksum(Save &s){
    uint16_t c=0x4658;
    uint8_t *p=(uint8_t*)&s;
    while(p<(uint8_t*)&s.crc){
        c^=*p++;
        for(uint8_t i=0;i<8;i++)c=(c&1)?(c>>1)^0xa001:c>>1;
    }
    return c;
}
static uint32_t saveAddress(uint8_t i){return saveBase+uint16_t(i)*256;}
static void restore(){
    Save &s=*(Save*)screen;
    slot=31;seq=0;
    memset(&j,0,sizeof j);
    // Look for the latest header first. Only that record needs its checksum,
    // unless it is torn, and the music does not have to wait for 32 of them.
    // Then look once more, in case a torn header stood in front of a later one.
    uint32_t seen=0;
    bool found=false;
    for(;;){
        uint8_t best=32;
        uint16_t top=seq;
        for(uint8_t i=0;i<32;i++){
            fetch(saveAddress(i),&s,offsetof(Save,state.version)+1);
            if((seen>>i)&1||(s.state.version!=13&&s.state.version!=12))continue;
            if((best==32&&!found)||int16_t(s.seq-top)>0){best=i;top=s.seq;}
        }
        if(best==32)return;
        fetch(saveAddress(best),&s,sizeof s);
        if(s.crc==checksum(s)&&(!found||int16_t(top-seq)>0)){slot=best;seq=top;j=s.state;found=true;}
        seen|=1UL<<best;
    }
}
static void checkpoint(bool active){
    Save &s=*(Save*)screen;
    j.version=active?13:12;
    s.seq=++seq;s.state=j;s.crc=checksum(s);
    slot=(slot+1)&31;
    // Never reprogram a torn page. At sector boundaries erase only the older bank.
    while(slot&15){
        fetch(saveAddress(slot),screen+256,256);
        uint16_t i=256;
        while(i<512&&screen[i]==255)++i;
        if(i==512)break;
        slot=(slot+1)&31;
    }
    record(saveAddress(slot),&s,sizeof s);
}
