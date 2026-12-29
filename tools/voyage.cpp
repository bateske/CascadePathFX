// Native integration runner. Include the linked translation unit, with identical
// state machine, FX bank, 128x64 rasterizer and sound scheduler to the AVR.
#define HOST
#include <stdlib.h>
#include "CascadePathFX.cpp"
using namespace game;
static FILE *recording,*taping;
static bool heard[SFX_FILM+16],ever[SFX_FILM+16];
static void step(int keys=0){
    update(keys);
    for(auto &c:cues)if(c.pos<c.limit)for(int i=SFX_TICK;i<SFX_FILM+16;i++){
        Track t;::load(i,&t);
        if(t.pos==c.pos)heard[i]=ever[i]=true;
    }
    draw();
    uint8_t sound[256];
    refill(sound);refill(sound+128);
    if(taping)fwrite(sound,1,256,taping);
    if(recording)fwrite(screen,1,1024,recording);
    assert(row>=0&&row<32);
    assert(j.target<=17&&j.month<12);
    for(int i=0;i<8;i++)assert(j.stock[i]<=cap(i));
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
    for(int i=0;row!=r;i++){
        if(i==20){fprintf(stderr,"no row %d in mode %d\n",r,mode);abort();}
        tap(DOWN_BUTTON);
    }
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
        for(int k=0;k<8;k++)j.stock[k]=cap(k)/2;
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
// What the hands do, and what they hear for it.
static void hears(int id,int key){
    memset(heard,0,sizeof heard);
    if(key>=0)step(key);
    step();
    if(!heard[id]){fprintf(stderr,"sound %d missing in mode %d, row %d\n",id,mode,row);abort();}
}
static void trouble(int n,int yes,int no){
    for(int k=0;k<2;k++){
        reset();departure(0);j.stock[MEDS]=j.stock[WHEEL]=2;
        note=n;part=WHEEL;victim=1;enter(INCIDENT);film=255;
        hears(k?no:yes,k?B_BUTTON:A_BUTTON);
    }
}
static void soundCheck(){
    reset();hears(SFX_PAGE,B_BUTTON);hears(SFX_PAGE,RIGHT_BUTTON);hears(SFX_BACK,B_BUTTON);
    hears(SFX_PAGE,A_BUTTON);next(0);hears(SFX_CHOOSE,A_BUTTON);hears(SFX_LETTER,UP_BUTTON);hears(SFX_PAGE,A_BUTTON);
    hears(SFX_TICK,UP_BUTTON);tap(A_BUTTON);assert(mode==SHOP);
    hears(SFX_TICK,UP_BUTTON);next(FOOD);hears(SFX_COIN,RIGHT_BUTTON);hears(SFX_COIN,LEFT_BUTTON);{int purse=j.dollars;j.dollars=0;hears(SFX_DENY,RIGHT_BUTTON);j.dollars=purse;}
    next(NITEM);hears(SFX_FILM+1,A_BUTTON);hears(SFX_TICK,A_BUTTON);tap(B_BUTTON);hears(SFX_WHIP,B_BUTTON);
    hears(SFX_BACK,B_BUTTON);next(11);hears(SFX_CLASP,A_BUTTON);next(10);hears(SFX_PAGE,A_BUTTON);tap(B_BUTTON);
    next(1);tap(A_BUTTON);hears(SFX_DENY,A_BUTTON);j.sick[0]=1;hears(SFX_HEAL,A_BUTTON);tap(B_BUTTON);
    next(3);tap(A_BUTTON);film=255;hears(SFX_DAWN,A_BUTTON);
    // Rifle, reload, a hit, riders far and near.
    next(2);tap(A_BUTTON);film=255;step();
    for(auto &t:critters)t.y=300;
    memset(heard,0,sizeof heard);for(int i=0;i<9;i++)step(RIGHT_BUTTON);assert(heard[SFX_STEP]);
    step();hears(SFX_SHOT,A_BUTTON);memset(heard,0,sizeof heard);for(int i=0;i<12;i++)step();assert(heard[SFX_COCK]);
    critters[0]={int16_t(px+30),py,1,1,0};ax=1;ay=0;hears(SFX_FELLED,A_BUTTON);
    for(int i=0;i<14;i++)step();hears(SFX_GOOD,B_BUTTON);
    reset();departure(0);hunt(true);memset(heard,0,sizeof heard);for(int i=0;i<30;i++)step();assert(heard[SFX_FAR]);
    while(mode==HUNT)step();
    assert(heard[SFX_NEAR]&&heard[SFX_BAD]);
    reset();departure(0);tap(B_BUTTON);j.stock[SHOTS]=0;next(2);hears(SFX_DRY,A_BUTTON);
    // A trout landed, and one that got away.
    for(int k=0;k<2;k++){
        reset();departure(0);tap(B_BUTTON);j.left=9;next(9);tap(A_BUTTON);film=255;hears(SFX_PLOP,-1);
        memset(heard,0,sizeof heard);
        for(int i=0;i<500&&mode==FISH&&!heard[k?SFX_SNAP:SFX_LAND];i++)step(!lineLB?0:k||strain<72?A_BUTTON:0);
        assert(heard[SFX_BITE]&&heard[SFX_REEL]&&heard[k?SFX_SNAP:SFX_LAND]);
        assert(!k||heard[SFX_CREAK]);
    }
    // Fords and rapids.
    for(int k=0;k<2;k++){
        reset();departure(0);j.target=KANSAS;j.left=0;enter(CROSS);
        hears(SFX_LAUNCH,A_BUTTON);cause=k;memset(heard,0,sizeof heard);
        while(mode==FERRY)step();
        step();assert(k?heard[SFX_SWAMP]:heard[SFX_GOOD]);
    }
    reset();departure(0);raft();film=255;memset(heard,0,sizeof heard);
    while(mode==RAFT)step(timer>200?RIGHT_BUTTON:0);
    assert(heard[SFX_ROCK]&&heard[SFX_PADDLE]&&heard[SFX_LANDING]&&heard[SFX_FILM+12]);
    // Troubles: how they come, and how each answer sounds.
    trouble(ILL,SFX_HEAL,SFX_BAD);trouble(BROKEN,SFX_HAMMER,SFX_HAMMER);trouble(THEFT,SFX_COCK,SFX_BAD);
    trouble(LOST_OX,SFX_OXBELL,SFX_BAD);trouble(FIRE,SFX_BAD,SFX_BAD);trouble(STUCK,SFX_WHIP,SFX_WHIP);
    trouble(TORNADO,SFX_DAWN,SFX_BAD);trouble(NEIGHBOR,SFX_GOOD,SFX_BACK);
    const int coming[12]={SFX_COUGH,SFX_SPLIT,SFX_NEAR,SFX_OXBELL,SFX_FIRE,SFX_DAWN,SFX_MUD,SFX_GUST,SFX_THUNDER,SFX_PLOP,SFX_GUST,SFX_WHISTLE};
    unsigned met=0;
    for(int i=1;i<60000&&met!=4095;i++){   // every trouble the road can bring, and every sky
        reset();departure(0);j.target=i&1?KANSAS:GREEN;j.left=90;j.month=i%12;j.stock[COATS]=20;seed=i;
        if(i%50==0)j.keepsake.grave=j.miles+5;
        enter(DRIVE);cues[0].pos=cues[0].limit;cues[1].pos=cues[1].limit;travel();
        int n=note,m=mode;memset(heard,0,sizeof heard);film=255;step();
        if(m==INCIDENT){if(!heard[coming[n]]){fprintf(stderr,"trouble %d came without its sound\n",n);abort();}met|=1u<<n;}
    }
    assert(met==4095);
    reset();departure(0);death(2,3);hears(SFX_FILM+11,-1);
    reset();departure(0);raft();film=255;timer=60;j.health[0]=j.health[1]=j.health[2]=j.health[3]=j.health[4]=9;   // a rock that takes someone
    rocks[0]={64,84,0,0,0};memset(heard,0,sizeof heard);for(int i=0;i<4;i++)step();assert(mode==RAFT&&film==255&&heard[SFX_TOLL]);
    reset();departure(0);enter(EPITAPH);hears(SFX_CHISEL,A_BUTTON);
    reset();departure(0);j.left=0;j.target=KEARNEY;enter(SIGN);hears(SFX_PAGE,UP_BUTTON);j.dollars=900;for(int k=0;k<8;k++)j.stock[k]=cap(k)/2;hears(SFX_SIGN,A_BUTTON);
    for(int i=SFX_TICK;i<=SFX_WHIP;i++)if(!ever[i]){fprintf(stderr,"sound %d is never heard\n",i);abort();}
    printf("%d sounds heard where they belong\n",SFX_WHIP-SFX_TICK+1);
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
        movie(i);anim=0;clip(name,reel.length);
        assert(film==i);step();assert(film==255);
    }
}
int main(){
    FILE *f=fopen("build/CascadePathFX-data.bin","rb");assert(f);
    size_t read=fread(storage,1,sizeof storage,f);fclose(f);assert(read==DATA_BYTES);
    setbuf(stdout,NULL);footage();checkPages();soundCheck();
    fullTrip(0,false,false,false);
    fullTrip(1,true,true,false);
    fullTrip(2,false,true,false);
    fullTrip(0,false,false,true);
    return 0;
}
