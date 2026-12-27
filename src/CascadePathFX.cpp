// Daily simulation and journal adapted from Cascade Path for CHGame.
#include "machine.h"

namespace game {
enum Mode : uint8_t {
    RESUME, BOOK, NAME, SHOP, CAMP, PARTY, MAP, TALK, TRADE, REST, DRIVE, SIGN,
    FORK, CROSS, FERRY, INCIDENT, ANSWER, HUNT, RAFT, EPITAPH, ENDING, RECORDS, DIARY, ADVICE, STORY, FISH, SCOUT,
    TITLE, HISTORY, GUIDE, CINEMA, JUKEBOX, ARCHIVE
};
enum Goods : uint8_t { OX, FOOD, SHOTS, COATS, MEDS, WHEEL, AXLE, TONGUE, NITEM };
enum Town : uint8_t {
    HOME, KANSAS, BLUE_FORD, KEARNEY, CHIMNEY, LARAMIE, ROCK, PASS, GREEN,
    BRIDGER, SODA, HALL, SNAKE, BOISE, BLUES, WALLA, DALLES, FINISH
};
enum Site : uint8_t { POST, RIVER, VISTA, CHOICE };

static uint8_t held,press,repeatAge;
static uint16_t seed=47521;
static int roll(uint8_t n){
    seed^=seed<<7;seed^=seed>>9;seed^=seed<<8;
    return seed%n;
}
static uint8_t musicFor(uint8_t site){
    static const uint8_t songs[] PROGMEM={0,6,17,2,5,16,8,7,6,1,17,19,6,16,7,2,11,4};
    return pgm_read_byte(songs+site);
}
static uint8_t filmMusic(uint8_t i){
    static const uint8_t tracks[] PROGMEM={0,0,6,2,5,8,7,3,9,10,11,12,4,13,14,15};
    return pgm_read_byte(tracks+i);
}
static int kind(uint8_t i){
    static const uint8_t types[] PROGMEM={0,1,1,0,2,0,2,3,1,0,2,0,1,0,3,0,3,2};
    return pgm_read_byte(types+i);
}
static uint8_t mileage(uint8_t i){
    static const uint8_t miles[] PROGMEM={0,102,83,119,250,86,190,102,57,125,144,57,182,114,160,55,125,100};
    return pgm_read_byte(miles+i);
}
static const uint8_t lengths[]={31,28,31,30,31,30,31,31,30,31,30,31};
static const uint8_t lots[]={2,50,20,1,1,1,1,1};
static const uint8_t prices[]={40,10,2,10,5,10,10,10};
static const uint16_t caps[]={20,2000,9999,255,99,3,3,3};
struct Entry { uint16_t score; char initials[3]; uint8_t job; };
struct Keepsake { Entry hall[10]; uint16_t grave; char lost[7]; uint8_t ash; };
struct Journal {
    uint32_t visited;
    uint16_t stock[NITEM], dollars, elapsed, miles, left, leg, kills;
    char names[5][7];
    uint8_t health[5], sick[5], dead[5];
    uint8_t job, month, day, pace, diet, target, sky, depth, version;
    Keepsake keepsake;
    uint16_t bookMiles[8];
    uint8_t bookEvent[8];
    uint8_t decisions[5], edition;  // two bits per site
    uint16_t stamps;  // retained across trips with the best ten and the last grave
};

// The current stop and choices survive power loss, including an unfinished fork.
static Journal j;
static Mode mode, back;
static uint16_t timer;
static int row, edit, letter, rest, note, victim, cause, part, offer, want;
static int baseline[NITEM];

static uint16_t message,notice;
static uint8_t noticeTicks,forecast,film=255,filmFrame,filmLength;
static uint16_t anim;
static uint8_t phaseOfDay(){return (anim>>2);}
static Mode source,historySource;
static int location,originalRow;
static bool a,b,sel,breakdown,chasing=true;
static void toast(uint16_t t){notice=t;noticeTicks=42;}
static void movie(uint8_t id,uint8_t track){
    film=id;filmFrame=0;
    fetch(COUNTS+id,&filmLength,1);
    play(track);
}
static void title();
static int dx,dy;
static int fit(int n,int lo,int hi){ return n<lo?lo:n>hi?hi:n; }
static int dist(int n){ return n<0?-n:n; }
static int looped(int n,int size){ return (n+size)%size; }
static void enter(Mode m,int r=0){
    // Let the incoming page spend all its pixels on the new decision.

    mode=m;row=r;timer=0;breakdown=false;noticeTicks=0;
}
static void move(int n){ row=looped(row+dy,n); }
static void lose(int k,int n){ j.stock[k]=fit(j.stock[k]-n,0,caps[k]); }
static int alive(){
    int n=0;
    for(int i=0;i<5;i++) n+=(j.health[i]>0);
    return n;
}
static int pick(){
    int v=roll(5);
    for(int i=0;i<5&&!j.health[v];i++) v=(v+1)%5;
    return v;
}
static int grade(){
    int hp=0;
    for(int i=0;i<5;i++)hp+=j.health[i];
    return fit(hp/(25*fit(alive(),1,5)),0,3);
}
static int stake(){ return 400*(4>>j.job); }
static bool atPost(){return !j.left&&kind(j.target)==POST;}
enum Trouble { ILL, BROKEN, THEFT, LOST_OX, FIRE, BERRIES, STUCK, GRAVE, TORNADO, WATER, BLIZZARD, NEIGHBOR };
enum Record { GOT_GAME=12, TRADED, CROSSED, SWAMPED, BURIAL, RAPIDS, TROUT };
static void logbook(int code){
    for(int i=7;i>0;i--){
        j.bookMiles[i]=j.bookMiles[i-1];
        j.bookEvent[i]=j.bookEvent[i-1];
    }
    j.bookMiles[0]=j.miles;
    j.bookEvent[0]=code+1;
}
static int price(int item){
    int p=prices[item];
    int k=(j.target>=KEARNEY)+(j.target>=LARAMIE)+(j.target>=BRIDGER)+
        (j.target>=HALL)+(j.target>=BOISE)+(j.target>=WALLA);
    if(item==OX&&j.target!=HOME)p/=2;
    return (p*(4+k)+2)/4;
}
static int unit(int item){return item==OX&&j.target!=HOME?1:lots[item];}
static int guideFee(){return fit(1+j.kills/4,1,6);}

// Two 4 KiB sectors. Append 256-byte records, alternating sectors on wrap.
// CRC and sequence protect the last intact checkpoint if a write is interrupted.
#include "journal.h"
static void camp(){enter(CAMP);play(3);}
static void shop(){
    for(int i=0;i<NITEM;i++)baseline[i]=j.stock[i];
    enter(SHOP);
}
static void newGame(){

    auto old=j.keepsake;
    uint16_t stamps=j.stamps;
    memset(&j,0,sizeof j);
    j.keepsake=old;j.stamps=stamps;
    static const char names[5][7] PROGMEM={"ADA","JONAH","NELL","EMMET","IDA"};
    memcpy_P(j.names,names,sizeof names);
    memset(j.health,100,5);
    j.month=3;j.day=1;j.visited=1;j.edition=roll(251);
    logbook(32+HOME);
    enter(BOOK,7);play(1);
}

static void title(){
    restore();
    enter(TITLE);
    play(0);
}
static uint16_t chapter(int i){
    int draw=i==FINISH?j.edition+2:uint8_t(j.edition*(i*2+1)+i*31);
    return STORIES+(i*3+draw%3)*512u;
}
struct Delta {int8_t kind,amount;};
static int latest(){
    int i=j.target;
    while(i&&!(j.visited&(1UL<<i)))--i;
    return i;
}
static int remembered(int i){
    int n=(j.decisions[i/4]>>((i%4)*2))&3;
    return n==3?0:n;
}
static void openStory(int site){
    source=mode;originalRow=row;location=site;
    enter(STORY);
    effect(20);
}

static void storyKeys(){
    if(b||(a&&remembered(location))){enter(source,originalRow);return;}
    move(2);
    if(!a)return;
    Delta changes[2];
    fetch(chapter(location)+502+row*4,changes,4);
    for(auto d:changes){
        int k=d.kind;
        int n=k<8?j.stock[k]:j.dollars;
        if(k<9&&(n+d.amount<0||(k==OX&&d.amount<0&&n+d.amount<1))){
            toast(T("CANNOT AFFORD")); effect(23);return;
        }
    }
    for(auto d:changes){
        int n=d.amount;
        if(d.kind<8)lose(d.kind,-n);
        else if(d.kind==8)j.dollars+=n;
        else for(auto &v:j.health)if(v)v=fit(v+n,1,100);
    }
    j.decisions[location/4]|=(row+1)<<((location%4)*2);
    if(location!=FINISH)checkpoint(true);
    effect(22);

}
static void depart(int dest){
    j.left=j.leg=(dest==SODA&&j.target==BRIDGER)?162:
                 (dest==DALLES&&j.target==WALLA)?120:mileage(dest);
    j.target=dest;
    enter(DRIVE);play(musicFor(dest));
}
static void answer(uint16_t msg){
    message=msg;
    enter(ANSWER);
}
static void death(int v,int why){
    logbook(BURIAL);
    j.health[v]=0;
    j.dead[v]=why;

    victim=v;cause=why;
    answer(T("DIED ON THE TRAIL"));
    movie(11,12);
}
static void hurt(int v,int n,int why){
    if(j.health[v]<=n)death(v,why);
    else j.health[v]-=n;
}
static void arrive(){
    j.visited |= (1UL<<j.target);
    logbook(32+j.target);
    int r=j.target;
    j.depth=(r==GREEN?40:r==SNAKE?12:2)+roll(5)+((j.sky==2||j.sky==3)?3:0);

    if(r==FINISH){checkpoint(false);enter(ENDING);}
    else {checkpoint(true);enter(SIGN);}
    static const uint8_t shots[] PROGMEM={1,2,2,3,4,3,5,6,2,3,7,3,2,3,6,3,10,12};
    movie(pgm_read_byte(shots+r),musicFor(r));
}

// Sleep, trade, hunt and travel all spend days against the same clock.
static bool day(bool sleep){
    j.elapsed++;
    if(++j.day>lengths[j.month]){j.month=(j.month+1)%12;j.day=1;}
    bool high=(j.target>=ROCK&&j.target<=BRIDGER)||j.target==BLUES||j.target==DALLES;
    bool cold=j.month<2||j.month>=10||(high&&(j.month<4||j.month>=9));
    int r=roll(100);
    j.sky=cold?(r<47?4:5):r<9?3:r<27?2:r<51&&j.month>=5&&j.month<=7?1:0;
    int n=alive(),food=n*(3-j.diet);
    bool hungry=j.stock[FOOD]<food;
    lose(FOOD,food);
    int stress=(sleep?0:j.pace)+j.diet+(j.sky==1)+(cold?(j.stock[COATS]<n*2?3:1):0);
    if(hungry)stress+=6;
    for(int v=0;v<5;v++)if(j.health[v]){
        int damage=(sleep?-11:-1)+stress+(j.sick[v]?5:0);
        if(hungry&&damage<5)damage=5;
        if(damage>=j.health[v]){death(v,hungry?9:j.sick[v]?j.sick[v]:8);return false;}
        j.health[v]=fit(j.health[v]-damage,1,100);
        if(j.sick[v]&&roll(100)<(sleep?35:4))j.sick[v]=0;
    }
    return true;
}

static void travel(){
    if(!day(false))return;
    int ground=j.target<=LARAMIE?18:12;
    int speed=ground+fit(j.stock[OX],0,10)-6+j.pace*4+roll(7)-3;
    if(j.sky==3||j.sky==4)speed-=6;
    if(!j.stock[OX])speed=2;
    int miles=fit(speed,1,j.left);
    j.left-=miles;j.miles+=miles;
    if(!j.left){arrive();return;}
    int v=pick(),chance=roll(100);
    if(j.keepsake.grave>j.miles-miles&&j.keepsake.grave<=j.miles)note=GRAVE;
    else if(!j.sick[v]&&roll(100)<(3+j.diet*2+j.pace+(j.stock[COATS]<alive()?5:0)+(j.target==SNAKE?3:0))){
        note=ILL;
        victim=v;
        cause=j.sick[v]=1+roll(7);
    }
    else if(chance<4){note=BROKEN;part=WHEEL+roll(3);}
    else if(chance<6)note=THEFT;
    else if(chance<8&&j.stock[OX])note=LOST_OX;
    else if(chance<9)note=FIRE;
    else if(chance<11)note=BERRIES;
    else if(chance<15&&(j.target==GREEN||j.target==BRIDGER||j.target==DALLES||j.target==WALLA))note=STUCK;
    else if(chance<18&&j.sky==3&&j.target<LARAMIE)note=TORNADO;
    else if(chance<19&&j.sky==4)note=BLIZZARD;
    else if(chance<19&&j.sky==1)note=WATER;
    else if(chance==20&&j.stock[FOOD]>=50)note=NEIGHBOR;
    else if(!j.stock[FOOD]){effect(23);answer(T("No food left.\nHunt or seek a trade!"));return;}
    else return;
    effect(20);
    logbook(note);
    enter(INCIDENT);
    static const uint8_t scenes[] PROGMEM={7,15,9,1,8,13,6,11,8,2,8,7};
    uint8_t scene=pgm_read_byte(scenes+note);
    // Follow a relevant establishing shot with a moving incident panel.
    if(note==BROKEN||note==THEFT||note==GRAVE||note==BLIZZARD||note==TORNADO)movie(scene,filmMusic(scene));
    else play(note==BERRIES||note==NEIGHBOR?18:note==ILL?12:9);
}
static void spend(int n){
    bool resting=mode==REST;
    for(int i=0;i<n;i++)if(!day(true))return;
    camp();
    if(resting&&j.stock[FOOD]){
        effect(22);toast(T("RESTED"));
    }
}
static void hunt(bool raid=false);
static void resolve(){
    switch(note){
    case ILL:
        if(a&&j.stock[MEDS]){
            lose(MEDS,1);j.sick[victim]=0;
            effect(22);answer(cause==5?T("Set the arm at dusk."):T("On the mend by dawn."));
        }else camp();
        break;
    case BROKEN:
        if(a&&j.stock[part]){lose(part,1);effect(20);enter(DRIVE);}
        else spend(j.job==1?1:3);
        break;
    case THEFT:
        if(a&&j.stock[SHOTS]>=3)hunt(true);
        else {lose(FOOD,75);answer(T("They took our flour."));}
        break;
    case LOST_OX:
        if(a)spend(2);
        else {lose(OX,1);camp();}
        break;
    case FIRE: lose(FOOD,40);lose(COATS,1);camp();break;
    case BERRIES: lose(FOOD,-25);effect(22);camp();break;
    case STUCK:spend(3);break;
    case TORNADO:
        if(a)spend(2);
        else {lose(FOOD,50);lose(COATS,2);camp();}
        break;
    case BLIZZARD:
        if(a)spend(3);
        else {lose(OX,1);lose(MEDS,1);camp();}
        break;
    case WATER:
        if(a)spend(1);
        else {j.sick[pick()]=1;camp();}
        break;
    case NEIGHBOR:
        if(a){
            lose(FOOD,50);
            lose(MEDS,-1);
            effect(22);answer(T("They gave us a spare tonic."));
        }else camp();
        break;
    default:camp();break;
    }
}


// Compass shooting. Walking turns the barrel. Holding A plants the hunter
// and snaps a shot when an animal enters the sight after the reload.
struct Target { int x,y,v,k; };
static Target critters[3];
static int px,py,ax,ay,endX,endY,load,meat,mark;
static bool armed,raiding;
static void animal(Target &t){
    t.v=roll(2)?1:-1;
    t.x=t.v>0?-10:138;
    t.y=32+roll(71);
    t.k=roll(4);
    if(t.k==2&&j.target>=PASS)t.k=3;
    if(t.k==3&&j.target<PASS)t.k=2;
}
static void hunt(bool raid){
    if(!j.stock[SHOTS]){effect(23);answer(T("No bullets. Try trading."));return;}
    if(!raid&&j.stock[FOOD]>=2000){effect(23);answer(T("No room in the wagon."));return;}
    enter(HUNT);if(!raid)movie(14,14);else play(10);
    px=64;py=68;ax=-1;ay=0;load=meat=0;mark=-1;armed=false;
    raiding=raid;
    if(raid){
        // Telegraph three flanks. Attackers converge on the wagon in turn.
        int dir=j.miles&1?1:-1;
        critters[0]={12,68,1,4};
        critters[1]={64+42*dir,26,-dir,4};
        critters[2]={116,68,-1,4};
        return;
    }
    for(auto &t:critters)animal(t);
    critters[0]={23,j.kills?32+roll(70):66,1,1};
    critters[1].x=103;critters[1].y=39;
}
static void stalk(int sx,int sy){
    if(!(held&A_BUTTON))armed=true;
    bool fire=armed&&(held&A_BUTTON);
    if(sx||sy){
        ax=sx;ay=sy;
        if(!fire&&!raiding){
            px=fit(px+sx,8,119);
            py=fit(py+sy,27,106);
        }
    }
    if(load)load--;
    mark=-1;
    int nearest=300,reachWagon=99;
    for(int i=0;i<3;i++){
        auto &t=critters[i];
        if(raiding){
            if(t.k<0)continue;
            if(timer>i*34&&timer%2){
                t.x+=t.v;
                if(t.y<py)t.y++;
            }
            reachWagon=fit(dist(t.x-px),0,reachWagon);
        }else{
            if(t.k<2||timer%2)t.x+=t.v;
            if(t.x< -12||t.x>140)animal(t);
        }
        if(t.x<0||t.x>127)continue;
        int x=t.x-px,y=t.y-py,d=x*ax+y*ay;
        int reach=t.k==0?4:7;
        if(d>=0&&d<nearest&&dist(x*ay-y*ax)<=reach*(ax&&ay?2:1)){
            mark=i;nearest=d;
        }
    }
    if(!load&&j.stock[SHOTS]&&meat<100&&(a||(fire&&mark>=0))){
        load=13;lose(SHOTS,1);
        effect(21);
        endX=px+ax*128;endY=py+ay*128;
        if(mark>=0){
            auto &t=critters[mark];
            endX=t.x;endY=t.y;

            if(raiding){
                t.k=-1;
                meat++;
            }else{
                int result=t.k==0?8:t.k==1?57:100;
                meat=fit(meat+result,0,100);
                j.kills++;


                animal(t);
            }
            mark=-1;
        }
    }
    if(raiding){
        if(meat==3){
            if(!load){effect(22);answer(T("No more hoofbeats.\nThe wagon is safe."));}
        }else if(b||!j.stock[SHOTS]||reachWagon<8){
            lose(FOOD,75);effect(23);answer(T("They got our flour."));
            if(!b){hurt(pick(),18,8);}
        }
        return;
    }
    if(b||timer>=390||((!j.stock[SHOTS]||meat==100)&&load==0)){
        meat=fit(meat,0,2000-j.stock[FOOD]);
        if(meat)logbook(GOT_GAME);
        lose(FOOD,-meat);
        if(day(false)){
            answer(T("HUNT FINISHED"));
        }
    }
}

static int hazard(int method){
    if(method==2)return 2;
    int d=j.depth;
    if(!method)return d<=4?(j.target==BLUE_FORD?12:4):d<=6?32:90;
    return d<4?53:10+(j.sky==3?15:0)+(j.target==SNAKE?12:0);
}
static void crossing(){
    if(row==3){
        if(day(true)){j.depth=fit(j.depth+roll(5)-3,j.target==GREEN?38:2,50);effect(20);}
        return;
    }
    if(row==2){
        if(j.target==BLUE_FORD){effect(23);toast(T("CLOSED"));return;}
        if(j.target==SNAKE?j.stock[COATS]<guideFee():j.dollars<5){
            effect(23);toast(j.target==SNAKE?T("COATS?"):T("CASH?"));return;
        }
    }
    int method=row,risk=hazard(row);
    if(!day(false))return;
    if(method==2){
        if(j.target==SNAKE)lose(COATS,guideFee());
        else j.dollars-=5;
    }
    cause=roll(100)<risk;
    enter(FERRY,method);play(6);
    effect(20);
}
static void landed(){
    logbook(cause?SWAMPED:CROSSED);
    depart(j.target==GREEN?SODA:j.target+1);
    if(cause){
        lose(FOOD,65);lose(SHOTS,15);lose(OX,1);
        answer(T("Wagon swamped! Lost one ox,\nup to 65 lb and 15 shots."));
        if(roll(5)==0)death(pick(),10);
        else hurt(pick(),20,10);
    }else {toast(T("ACROSS"));effect(22);}
}

static Target rocks[5];
static int boat,drift,hits;
static void raft(){
    enter(RAFT);movie(10,11);
    boat=64*8;drift=hits=0;
    int y=-15;
    for(auto &t:rocks){t.x=27+roll(76);t.y=y;y-=37;}
}
static void steer(int sx){
    if(timer<=52){if(a)timer=52;return;}
    if(timer==375)effect(23);

    drift=fit(drift+sx*3,-17,17);
    if(!sx)drift=drift*7/8;
    boat=fit(boat+drift,23*8,105*8);
    for(auto &t:rocks){
        t.y+=2;
        if(t.y>127&&timer<348){t.y-=185;t.x=25+roll(78);}
        if(t.y>=86&&t.y<=87&&dist(t.x-boat/8)<14){
            effect(23);hits++;lose(FOOD,40);lose(SHOTS,10);
            int now=timer,v=pick();
            hurt(v,24,10);
            if(mode!=RAFT){
                if(!alive())return;
                mode=RAFT;timer=now;film=255;

            }
        }
    }
    if(timer>=460||(timer>=426&&boat>90*8)){
        bool dock=boat>90*8;
        if(!dock)lose(FOOD,100);
        j.miles+=100;
        j.target=FINISH;
        j.visited|=1UL<<FINISH;
        logbook(RAPIDS);
        checkpoint(false);effect(20);
        enter(ENDING,dock?1:2); movie(12,4);
    }
}

static int score(){
    auto s=j.stock;
    return j.target==FINISH&&!j.left?(alive()*(200+grade()*100)+50+s[OX]*4+
        2*(s[WHEEL]+s[AXLE]+s[TONGUE]+s[COATS])+s[SHOTS]/50+s[FOOD]/25+j.dollars/5)*(1+j.job):0;
}
static void honor(){
    // Only a successful journey earns stamps. Retain the best bits of earlier runs.
    uint16_t badges=1u<<j.job;
    if(alive()==5)badges|=1u<<3;
    if(!j.kills)badges|=1u<<4;
    if(row==1)badges|=1u<<5;
    if(row==0)badges|=1u<<6;
    if(j.miles>=2007)badges|=1u<<7;
    if(j.elapsed<=130)badges|=1u<<8;
    if(score()>=4000)badges|=1u<<9;
    if(!j.dollars)badges|=1u<<10;
    uint8_t pages=0;
    for(uint8_t i=0;i<=FINISH;i++)if(remembered(i))++pages;
    if(pages>=15)badges|=1u<<11;
    j.stamps|=badges;
    Entry result{};
    result.score=score();
    result.job=j.job;
    memcpy(result.initials,j.names[0],3);
    for(auto &entry:j.keepsake.hall)if(result.score>entry.score){
        Entry old=entry;
        entry=result;
        result=old;
    }
    checkpoint(false);
}

static void adjustShop(int step){
    if(row==NITEM)return;
    int total=j.stock[row]+step*unit(row),money=j.dollars-step*price(row);
    if(money<0||total>caps[row]||total<baseline[row]){
        effect(23);toast(money<0?T("CASH?"):total>caps[row]?T("FULL"):T("EMPTY"));return;
    }
    j.stock[row]=total;j.dollars=money;effect(20);
}
static void bargain(){
    // Coming back to the same camp on the same day gives the same deal.
    uint32_t key=(j.elapsed*73u+j.miles*101u+31u)*1597334677u;
    offer=(key>>22)%NITEM;
    want=(offer+1+(key>>14)%(NITEM-1))%NITEM;
    enter(TRADE);
}
static void proceed(){
    if(j.left){enter(DRIVE);play(musicFor(j.target));return;}
    if(j.target==FINISH){enter(ENDING);return;}
    if(kind(j.target)==CHOICE)enter(FORK);
    else if(kind(j.target)==RIVER)enter(CROSS);
    else if(j.target==HOME&&!j.stock[OX]){effect(23);shop();}
    else depart(j.target+1);
}
static void choose(){
    if(j.target==DALLES){
        if(!row)raft();
        else if(j.dollars>=10){j.dollars-=10;depart(FINISH);}
        else effect(23);
    }else depart(j.target==PASS?(row?BRIDGER:GREEN):(row?WALLA:DALLES));
}
// Drift the lure into a lane, reel in short pulls. Deep fish fight longer.
static int hookX,hookY, strain, catchLB, lineLB;
static int poolX(int i){
    int x=(timer*(3-i)/2+i*47)%156;
    return i==1?142-x:x-14;
}
static void angling(int sx){
    if(b||timer>=540||catchLB==100){
        lose(FOOD,-catchLB);
        if(catchLB)logbook(TROUT);
        if(day(false)){
            answer(T("FISHING FINISHED"));
        }
        return;
    }
    bool reel=(held&A_BUTTON);
    hookX=fit(hookX+sx*2,8,119);
    hookY=fit(hookY+(reel?-2:1),49,107);
    if(!lineLB){
        for(int i=0;i<3;i++)if(dist(hookX-poolX(i))<9&&dist(hookY-(64+i*20))<6){
            lineLB=9+i*12;
            strain=0;effect(23);
        }
    }else{
        strain=fit(strain+(reel?7:-12),0,100);
        if(strain==100){
            lineLB=0;hookY=49;effect(24);toast(T("SNAP!"));
        }else if(hookY==49){
            catchLB=fit(catchLB+lineLB,0,100);lineLB=0;
            effect(22);
        }else if(strain>=70&&reel&&strain<77)effect(23);
    }
}
static void campAction(){
    switch(row){
    case 0:proceed();break;
    case 1:enter(PARTY);break;
    case 2:hunt();break;
    case 3:rest=2;enter(REST);movie(7,3);break;
    case 4:case 5:break;
    case 6:bargain();break;
    case 7:back=CAMP;enter(MAP,latest());break;
    case 8:enter(TALK);break;
    case 10:enter(DIARY);break;
    case 11:checkpoint(true);toast(T("SAVED"));effect(25);break;
    case 12:mute();toast(T("AUDIO TOGGLED"));break;
    case 13:checkpoint(true);title();break;
    case 9:
        if(atPost())shop();
        else {enter(FISH);movie(13,13);hookX=64;hookY=49;lineLB=catchLB=0;}
        break;
    }
}

static void update(uint8_t now){
    press=now&~held;
    repeatAge=now==held?repeatAge+1:0;
    held=now;
    a=press&A_BUTTON;b=press&B_BUTTON;
    int sx=!!(held&RIGHT_BUTTON)-!!(held&LEFT_BUTTON);
    int sy=!!(held&DOWN_BUTTON)-!!(held&UP_BUTTON);
    bool repeat=repeatAge==0||(repeatAge>=11&&repeatAge%3==2);
    dx=repeat?sx:0;dy=repeat?sy:0;
    sel=press&UP_BUTTON;
    anim++;
    if(noticeTicks)--noticeTicks;
    if(film!=255){
        if(a||b||(!(anim&1)&&++filmFrame>=filmLength)){
            film=255;
            if(mode==CINEMA)enter(ARCHIVE,row);
        }
        return;
    }
    ++timer;
    if(mode!=HUNT&&mode!=DRIVE&&mode!=RAFT&&mode!=FISH&&(press||dx||dy))effect(20);
    switch(mode){
    case TITLE:
        roll(251);
        if(a){if(j.version==13)enter(RESUME);else newGame();}
        else if(b)enter(GUIDE);
        else if(dx<0)enter(ARCHIVE);
        else if(dx>0)enter(JUKEBOX);
        else if(sel)enter(RECORDS);
        else if(dy>0){mute();toast(T("AUDIO TOGGLED"));}
        break;
    case GUIDE:
        if(a||b)title();else row=looped(row+dx+dy,5);
        break;
    case JUKEBOX:
        row=looped(row+dx+dy,20);play(row);
        if(a)mute();if(b)title();
        break;
    case ARCHIVE:
        row=looped(row+dx+dy,16);
        if(a){enter(CINEMA,row);movie(row,filmMusic(row));}
        if(b)title();
        break;
    case HISTORY:
        row=looped(row+dx+dy,18);
        if(b||a)enter(historySource,historySource==SIGN?0:row);
        break;
    case RESUME:
        move(2);
        if(a){if(row)newGame();else camp();}
        if(b)title();
        break;
    case BOOK:
        move(8);

        if(b){title();break;}
        if(row>=5&&row<7&&(a||dx)){
            int inc=dx?dx:1;
            if(row==5)j.job=looped(j.job+inc,3);
            else j.month=looped(j.month-2+inc,5)+2;
        }else if(a){
            if(row<5){edit=row;letter=0;enter(NAME);}
            else{
                static const uint16_t stock[]={6,500,60,8,3,1,1,1};
                j.dollars=stake();
                for(int i=0;i<NITEM;i++){
                    j.stock[i]=baseline[i]=0;
                    if(j.job==2&&i==FOOD)j.stock[i]=300;
                    else if(j.job==2&&i==COATS)j.stock[i]=5;
                    else j.stock[i]=stock[i];
                    j.dollars-=j.stock[i]/lots[i]*prices[i];
                }
                enter(SHOP,NITEM);
            }
        }
        break;
    case NAME:{
        auto s=j.names[edit];
        for(int i=0;i<6;i++)if(s[i]==0)s[i]=' ';
        if(dy){
            int c=s[letter]==' '?26:s[letter]-'A';
            c=looped(c-dy,27);s[letter]=c==26?' ':'A'+c;
        }
        letter=looped(letter+dx,6);
        if(a||b){
            for(int i=5;i>0&&s[i]==' ';i--)s[i]=0;
            if(s[0]==' ')s[0]='A';
            enter(BOOK,edit);
        }
        break;
    }
    case SHOP:
        move(NITEM+1);
        if((press&B_BUTTON)&&row!=NITEM){enter(ADVICE,row);break;}
        if(a&&row==NITEM){
            if(j.stock[OX]<2&&j.target==HOME){effect(23);row=0;break;}
            if(!j.target){depart(KANSAS);movie(1,0);}
            else camp();
            checkpoint(true);
        }else if(b){
            if(!j.target)enter(BOOK,7);
            else camp();
        }else if(dx||a)adjustShop(dx?dx:1);
        break;
    case ADVICE:if(a||b||sel)enter(SHOP,row);break;
    case CAMP:
        move(14);
        if(dx&&row!=4&&row!=5){row=(row+7)%14;break;}
        if(row==4||row==5){
            uint8_t &v=row==4?j.pace:j.diet;
            if(dx||a)v=looped(v+(dx?dx:1),3);
        }
        if(b)proceed();else if(a)campAction();
        break;
    case PARTY:
        move(5);
        if(b)camp();
        else if(a){
            if(!j.stock[MEDS]||!j.health[row]||(!j.sick[row]&&j.health[row]==100)){effect(23);break;}
            lose(MEDS,1);j.sick[row]=0;j.health[row]=fit(j.health[row]+25,0,100);
            effect(22);toast(T("HEALED"));
        }
        break;

    case DRIVE:
        if(b){camp();break;}
        if(sel){back=DRIVE;enter(MAP,latest());break;}
        if(press&(LEFT_BUTTON|RIGHT_BUTTON))chasing=!chasing;
        if(held&DOWN_BUTTON){
            --timer;
            if(held&A_BUTTON)anim+=7;
        }else if(timer>=((held&A_BUTTON)?6:30)){timer=0;travel();}
        break;
    case SCOUT:
        row=looped(row+dx,FINISH+1);
        if(a)forecast=(forecast+2)%6;
        if(b||dy)enter(MAP,row);
        break;
    case MAP:
        row=looped(row-dx,FINISH+1);
        if(dy<0){forecast=0;enter(SCOUT,row);}
        else if(dy>0){historySource=MAP;enter(HISTORY,row);}
        else if(a){
            if(row==latest()||remembered(row))openStory(row);
            else {historySource=MAP;enter(HISTORY,row);}
        }
        else if(b)enter(back);
        break;
    case DIARY:if(a||b)camp();break;
    case TALK:if(b)camp();else if(a)openStory(latest());break;
    case STORY:storyKeys();break;
    case FISH:angling(sx);break;
    case TRADE:
        if(b)camp();
        else if(a){
            if(j.stock[want]<lots[want]||j.stock[offer]+lots[offer]>caps[offer]){effect(23);break;}
            lose(want,lots[want]);lose(offer,-lots[offer]);
            logbook(TRADED);
            if(day(false)){effect(22);camp();}
        }else if(sel&&day(false))bargain();
        break;
    case REST:
        rest=fit(rest+dx-dy,1,9);
        if(b)camp();else if(a)spend(rest);
        break;
    case SIGN:if(a)proceed();else if(b)camp();else if(sel)openStory(j.target);else if(dy>0){historySource=SIGN;enter(HISTORY,j.target);}break;
    case FORK:move(2);if(b)camp();else if(a)choose();break;
    case CROSS:move(4);if(b)camp();else if(a)crossing();break;
    case FERRY:

        if(timer==40&&cause)effect(23);
        if(timer>=74)landed();
        break;
    case INCIDENT:if(a||b)resolve();break;
    case ANSWER:
        if(a||b){
            if(!alive())enter(EPITAPH);
            else camp();
        }
        break;
    case HUNT:stalk(sx,sy);break;
    case RAFT:steer(sx);break;
    case EPITAPH:
        move(4);
        if(a){
            auto &k=j.keepsake;
            k.grave=j.miles;k.ash=row;memcpy(k.lost,j.names[0],7);
            checkpoint(false);enter(ENDING);
        }
        break;
    case ENDING:
        if(dy&&alive()){openStory(FINISH);break;}
        if(dx)breakdown=!breakdown;
        if(a||b){
            if(alive())honor();
            title();
        }
        break;

    case RECORDS:if(a||b)title();else if(dx||dy)breakdown=!breakdown;break;
    default:break;
    }
}
#include "display.h"
} // game
#include "main.h"
