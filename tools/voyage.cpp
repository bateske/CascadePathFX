// Native integration runner. Include the linked translation unit, with identical
// state machine, FX bank, 128x64 rasterizer and sound scheduler to the AVR.
#define HOST
#include <stdlib.h>
#include "CascadePathFX.cpp"
using namespace game;
static FILE *recording;
static void step(int keys=0){
    update(keys);draw();
    uint8_t sound[256];
    refill(sound);refill(sound+128);
    if(recording)fwrite(screen,1,1024,recording);
    assert(row>=0&&row<32);
    assert(j.target<=17&&j.month<12);
    for(int i=0;i<8;i++)assert(j.stock[i]<=caps[i]);
}
static void tap(int key){
    step(key);step();
}
static void clip(const char* name,int n,int keys=0){
    char fn[160];
    snprintf(fn,sizeof fn,"build/%s.raw",name);
    recording=fopen(fn,"wb");assert(recording);
    for(int i=0;i<n;i++)step(keys);
    fclose(recording);recording=NULL;
}
static void next(int r){
    for(int i=0;row!=r;i++){assert(i<20);tap(DOWN_BUTTON);}
}
static void reset(){
    memset(storage+saveBase,255,8192);film=255;held=0;title();step();
}
static void departure(int job){
    tap(A_BUTTON);assert(mode==BOOK);
    if(job){
        tap(UP_BUTTON);tap(UP_BUTTON);
        for(int i=0;i<job;i++)tap(RIGHT_BUTTON);
        assert(j.job==job);next(7);
    }
    tap(A_BUTTON);assert(mode==SHOP);
    tap(A_BUTTON);assert(mode==DRIVE);tap(B_BUTTON);
}
static void fullTrip(int job,bool longWay,bool byWater,bool starve){
    reset();seed=1+job;
    departure(job);
    bool bought=false;
    for(int i=0;i<55000&&mode!=ENDING;i++){
        if(film!=255){tap(B_BUTTON);continue;}
        switch(mode){
        case DRIVE:
            if(j.stock[FOOD]<120&&!starve)tap(B_BUTTON);
            else step(A_BUTTON);
            break;
        case CAMP:
            if(j.stock[FOOD]<120&&!starve){
                next(9);tap(A_BUTTON);
            }else tap(B_BUTTON);
            break;
        case FISH:
            if(lineLB)step(strain>83?0:A_BUTTON);
            else if(catchLB>=66)tap(B_BUTTON);
            else step();
            break;
        case SHOP:
            if(!bought){next(1);while(j.dollars>=price(FOOD)+30&&j.stock[FOOD]<950)tap(RIGHT_BUTTON);bought=true;}
            next(8);tap(A_BUTTON);break;
        case SIGN:
            bought=false;tap(A_BUTTON);break;
        case CROSS:
            next(j.target!=BLUE_FORD&&j.target!=SNAKE&&j.dollars>=5?2:hazard(0)<hazard(1)?0:1);
            tap(A_BUTTON);break;
        case FORK:
            next(j.target==DALLES?!(byWater||j.dollars<10):longWay);
            tap(A_BUTTON);break;
        case RAFT:step(timer>360?RIGHT_BUTTON:0);break;
        case FERRY:step();break;
        case INCIDENT:tap(note==THEFT?B_BUTTON:A_BUTTON);break;
        case ANSWER:case EPITAPH:tap(A_BUTTON);break;
        default:fprintf(stderr,"unexpected mode %d\n",mode);abort();
        }
    }
    printf("career %d, long %d, river %d: %d miles / %d days, %d alive, %d points, mode %d\n",job,longWay,byWater,j.miles,j.elapsed,alive(),score(),mode);
    assert(mode==ENDING);
    if(film!=255)tap(B_BUTTON);
    if(starve)assert(!alive());
    else{
        assert(alive()&&j.target==FINISH);
        assert(j.miles==(longWay?2007:1871));
        tap(UP_BUTTON);assert(mode==STORY);
        tap(A_BUTTON);tap(A_BUTTON);assert(mode==ENDING);
        tap(A_BUTTON);assert(mode==TITLE&&j.keepsake.hall[0].score);
    }
}
static void checkPages(){
    for(int i=0;i<54;i++)for(int ans=0;ans<2;ans++){
        reset();departure(0);
        j.target=i/3;
        for(int n=0;n<256;n++){
            j.edition=n;
            if(chapter(j.target)==STORIES+512*i)break;
        }
        assert(chapter(j.target)==STORIES+512*i);
        enter(SIGN);tap(UP_BUTTON);assert(mode==STORY);
        for(int k=0;k<8;k++)j.stock[k]=caps[k]/2;
        j.dollars=500;
        next(ans);tap(A_BUTTON);assert(remembered(j.target)==ans+1);
        tap(B_BUTTON);
        if(j.target!=FINISH){restore();assert(remembered(j.target)==ans+1);}
    }
    reset();departure(0);
    for(int i=1;i<=85;i++){j.miles=i;checkpoint(true);restore();assert(j.miles==i);}
    storage[saveAddress(slot)+50]^=1;restore();assert(j.miles==84);
    checkpoint(true);restore();assert(j.miles==84);
    title();tap(A_BUTTON);assert(mode==RESUME);tap(A_BUTTON);assert(mode==CAMP);
    puts("108 decisions, 85 saves, torn-page recovery and resume passed");
}
static void footage(){
    reset();anim=0;clip("title",240);
    tap(A_BUTTON);clip("party",90);tap(A_BUTTON);clip("store",60);
    tap(A_BUTTON);clip("departure",240);film=255;
    j.target=7;j.left=85;j.miles=920;j.stock[FOOD]=675;j.sky=0;
    anim=0;chasing=true;clip("road",384,DOWN_BUTTON);
    tap(LEFT_BUTTON);anim=0;
    j.target=4;clip("plains",320,DOWN_BUTTON);
    j.target=14;anim=485;j.sky=4;clip("snow",120,DOWN_BUTTON);
    j.sky=0;anim=350;j.left=0;j.target=4;enter(SIGN);clip("sign",90);
    tap(UP_BUTTON);clip("choice",60);tap(A_BUTTON);clip("story",60);tap(B_BUTTON);
    tap(DOWN_BUTTON);clip("history",45);tap(B_BUTTON);
    tap(B_BUTTON);clip("camp",32);next(7);tap(A_BUTTON);clip("map",45);
    tap(B_BUTTON);next(1);tap(A_BUTTON);clip("stock",32);tap(B_BUTTON);
    hunt();film=255;step();
    recording=fopen("build/hunt.raw","wb");
    for(int i=0;i<120;i++)step(i<20?0:A_BUTTON);
    fclose(recording);recording=NULL;
    hunt(true);film=255;step();clip("raid",70,A_BUTTON);
    enter(FISH);hookX=64;hookY=49;lineLB=catchLB=0;
    recording=fopen("build/fish.raw","wb");
    for(int i=0;i<220;i++)step(lineLB&&strain<80?A_BUTTON:0);
    fclose(recording);recording=NULL;
    j.target=1;enter(CROSS);j.depth=7;clip("cross",50);
    enter(FERRY);cause=0;clip("ferry",70);
    raft();film=255;timer=55;
    recording=fopen("build/raft.raw","wb");
    for(int i=0;i<300;i++)step((i/25)&1?LEFT_BUTTON:RIGHT_BUTTON);
    fclose(recording);recording=NULL;
    enter(INCIDENT);note=ILL;victim=2;cause=1;clip("ill",30);
    note=FIRE;clip("fire",180);
    note=TORNADO;clip("storm",180);
    j.visited|=1ul<<16;j.target=16;enter(TALK);clip("letter",18);
    enter(RECORDS);breakdown=true;clip("stamps",18);
    for(int i=0;i<16;i++){
        char name[24];snprintf(name,sizeof name,"film%d",i);
        movie(i,filmMusic(i));anim=0;clip(name,filmLength*2-1);
    }
}
int main(){
    FILE *f=fopen("build/CascadePathFX-data.bin","rb");assert(f);
    size_t read=fread(storage,1,sizeof storage,f);fclose(f);assert(read==DATA_BYTES);
    setbuf(stdout,NULL);footage();checkPages();
    fullTrip(0,false,false,false);
    fullTrip(1,true,true,false);
    fullTrip(2,false,true,false);
    fullTrip(0,false,false,true);
    return 0;
}
