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
static uint8_t roll(uint8_t n){
    seed^=seed<<7;seed^=seed>>9;seed^=seed<<8;
    return seed%n;
}
static uint8_t musicFor(uint8_t site){
    return peek(D(0,6,17,2,5,16,8,7,6,1,17,19,6,16,7,2,11,4)+site);
}
static uint8_t filmMusic(uint8_t i){
    return peek(D(0,0,6,2,5,8,7,3,9,10,11,12,4,13,14,15)+i);
}
static uint8_t kind(uint8_t i){
    return peek(D(0,1,1,0,2,0,2,3,1,0,2,0,1,0,3,0,3,2)+i);
}
static uint8_t mileage(uint8_t i){
    return peek(D(0,102,83,119,250,86,190,102,57,125,144,57,182,114,160,55,125,100)+i);
}
static uint8_t lot(uint8_t i){return peek(D(2,50,20,1,1,1,1,1)+i);}
static uint8_t cost(uint8_t i){return peek(D(40,10,2,10,5,10,10,10)+i);}
static uint16_t cap(uint8_t i){return peek2(W(20,2000,9999,255,99,3,3,3)+i*2);}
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
static uint8_t row, edit, letter, rest, note, victim, cause, part, offer, want;

static uint16_t message,notice;
static uint8_t noticeTicks,forecast,film=255;
static uint16_t filmFrame,anim;
static struct{uint32_t at;uint16_t length;}__attribute__((packed)) reel;
static Mode source,historySource;
static uint8_t location,originalRow;
static bool a,b,sel,breakdown,chasing;
// The road. A day on the trail is 24 hours of six ticks, 4.6 seconds. The wagon
// rolls through all of it and the miles run down as it goes. Whatever happens is
// first said over the standing wagon, and the landmark is not seen until the party
// is within a day and a half or 32 miles of it: the loops are too short for more.
const uint8_t DAY=144,CROSSING=240,JOLT=130;
enum Word : uint8_t { ROLLING, LEAVING, TROUBLE, ARRIVED };
static uint8_t hour,stretch,word,spirits;   // ticks into the day, the miles it will bring, what is being said, health
static uint16_t gait,togo;                  // the turning of the wheels, miles left as the player reads them
static bool nigh,brisk;                     // landmark in sight, A pressed on the road and not just still held
static void toast(uint16_t t){notice=t;noticeTicks=42;}
static void movie(uint8_t id){
    film=id;filmFrame=0;
    fetch(FILMS+id*6,&reel,6);
    // Its tune starts from the top and its own sound runs beside it, 256 samples a picture.
    song=255;play(filmMusic(id));effect(SFX_FILM+id);
}
// Films 2 to 15 are shown once a trip, when their moment first comes. The top
// fourteen bits of the visited stops remember which. After that only the tune plays.
static bool premiere(uint8_t id){
    uint32_t bit=1UL<<(16+id);
    if(j.visited&bit){play(filmMusic(id));return false;}
    j.visited|=bit;
    movie(id);
    return true;
}
static void title();
static int8_t dx,dy;
static int fit(int n,int lo,int hi){ return n<lo?lo:n>hi?hi:n; }
static int dist(int n){ return n<0?-n:n; }
// Only one of these is ever on stage, so they share their memory.
struct Target { int16_t x,y; int8_t v,k; uint8_t down; };
static union { Target critters[3]; Target rocks[5]; uint16_t baseline[NITEM]; };
// Wrap a value that is at most one lap out.
static uint8_t looped(int8_t n,uint8_t size){ return n<0?n+size:n>=size?n-size:n; }
static bool leafing(){return mode==BOOK||mode==MAP||(mode>=DIARY&&mode<=STORY)||mode==SCOUT||mode==HISTORY||mode==GUIDE;}
static void enter(Mode m,uint8_t r=0){
    mode=m;row=r;timer=0;breakdown=false;noticeTicks=0;
    if(leafing())effect(SFX_PAGE);
}
static void move(uint8_t n){ row=looped(row+dy,n); }
static void lose(uint8_t k,int n){ j.stock[k]=fit(j.stock[k]-n,0,cap(k)); }
static uint8_t alive(){
    uint8_t n=0;
    for(uint8_t v:j.health)if(v)++n;
    return n;
}
static uint8_t pick(){
    uint8_t v=roll(5);
    for(uint8_t i=5;i--&&!j.health[v];)v=looped(v+1,5);
    return v;
}
static uint8_t grade(){
    int hp=0;
    for(uint8_t v:j.health)hp+=v;
    return fit(hp/(25*fit(alive(),1,5)),0,3);
}
static int stake(){ return 400*(4>>j.job); }
static bool atPost(){return !j.left&&kind(j.target)==POST;}
enum Trouble { ILL, BROKEN, THEFT, LOST_OX, FIRE, BERRIES, STUCK, GRAVE, TORNADO, WATER, BLIZZARD, NEIGHBOR };
enum Record { GOT_GAME=12, TRADED, CROSSED, SWAMPED, BURIAL, RAPIDS, TROUT };
static void logbook(uint8_t code){
    for(uint8_t i=7;i;i--){
        j.bookMiles[i]=j.bookMiles[i-1];
        j.bookEvent[i]=j.bookEvent[i-1];
    }
    j.bookMiles[0]=j.miles;
    j.bookEvent[0]=code+1;
}
static int price(uint8_t item){
    int p=cost(item);
    uint8_t k=(j.target>=KEARNEY)+(j.target>=LARAMIE)+(j.target>=BRIDGER)+
        (j.target>=HALL)+(j.target>=BOISE)+(j.target>=WALLA);
    if(item==OX&&j.target!=HOME)p/=2;
    return (p*(4+k)+2)/4;
}
static uint8_t unit(uint8_t item){return item==OX&&j.target!=HOME?1:lot(item);}
static uint8_t guideFee(){return fit(1+j.kills/4,1,6);}

// Two 4 KiB sectors. Append 256-byte records, alternating sectors on wrap.
// CRC and sequence protect the last intact checkpoint if a write is interrupted.
#include "journal.h"
static void camp(){enter(CAMP);play(3);}
static void shop(){
    memcpy(baseline,j.stock,sizeof baseline);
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
    enter(BOOK,7);movie(1);
}

static void title(){
    restore();
    hour=stretch=nigh=0;
    enter(TITLE);
    play(0);
}
static uint16_t chapter(uint8_t i){
    uint8_t draw=i==FINISH?j.edition+2:uint8_t(j.edition*(i*2+1)+i*31);
    return STORIES+(i*3+draw%3)*512u;
}
struct Delta {int8_t kind,amount;};
static uint8_t latest(){
    uint8_t i=j.target;
    while(i&&!(j.visited&(1UL<<i)))--i;
    return i;
}
static uint8_t remembered(uint8_t i){
    uint8_t n=(j.decisions[i/4]>>((i%4)*2))&3;
    return n==3?0:n;
}
static void openStory(uint8_t site){
    source=mode;originalRow=row;location=site;
    enter(STORY);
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
            toast(T("CANNOT AFFORD")); effect(SFX_DENY);return;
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
    effect(SFX_SIGN);

}
static void arrive();
// Back to whatever the party was doing. That is the road, if there is any left.
static void onward(){
    if(!j.left&&(j.visited>>j.target)&1){camp();return;}
    enter(DRIVE);play(musicFor(j.target));
    brisk=false;
    word=j.left==j.leg&&!hour?LEAVING:ROLLING;
    if(!j.left)arrive();   // somebody died on the last day out
}
static void roll_out(){
    onward();
    if(word!=LEAVING)effect(SFX_WHIP);
}
static void depart(uint8_t dest){
    j.left=j.leg=(dest==SODA&&j.target==BRIDGER)?162:
                 (dest==DALLES&&j.target==WALLA)?120:mileage(dest);
    j.target=dest;
    hour=stretch=nigh=0;
    roll_out();
}
static void answer(uint16_t msg){
    message=msg;
    enter(ANSWER);
}
static void death(uint8_t v,uint8_t why){
    logbook(BURIAL);
    j.health[v]=0;
    j.dead[v]=why;

    victim=v;cause=why;
    answer(T("DIED ON THE TRAIL"));
    play(filmMusic(11));effect(SFX_TOLL);
}
static void hurt(uint8_t v,uint8_t n,uint8_t why){
    if(j.health[v]<=n)death(v,why);
    else j.health[v]-=n;
}
static void arrive(){
    j.visited |= (1UL<<j.target);
    logbook(32+j.target);
    uint8_t r=j.target;
    j.depth=(r==GREEN?40:r==SNAKE?12:2)+roll(5)+((j.sky==2||j.sky==3)?3:0);

    checkpoint(r!=FINISH);
    word=ARRIVED;timer=0;effect(SFX_OXBELL);
}
// Would you like to look around? The rivers keep their film for the crossing.
static void look(){
    if(j.target==FINISH){enter(ENDING);movie(12);return;}
    enter(SIGN);
    uint8_t f=peek(D(0,0,0,3,4,3,5,6,0,3,7,3,0,3,6,3,0,0)+j.target);
    if(!f||!premiere(f))play(musicFor(j.target));
}

// Sleep, trade, hunt and travel all spend days against the same clock.
static bool day(bool sleep){
    j.elapsed++;
    if(++j.day>peek(D(31,28,31,30,31,30,31,31,30,31,30,31)+j.month)){j.month=(j.month+1)%12;j.day=1;}
    bool high=(j.target>=ROCK&&j.target<=BRIDGER)||j.target==BLUES||j.target==DALLES;
    bool cold=j.month<2||j.month>=10||(high&&(j.month<4||j.month>=9));
    uint8_t r=roll(100);
    j.sky=cold?(r<47?4:5):r<9?3:r<27?2:r<51&&j.month>=5&&j.month<=7?1:0;
    uint8_t n=alive(),food=n*(3-j.diet);
    bool hungry=j.stock[FOOD]<food;
    lose(FOOD,food);
    uint8_t stress=(sleep?0:j.pace)+j.diet+(j.sky==1)+(cold?(j.stock[COATS]<n*2?3:1):0);
    if(hungry)stress+=6;
    for(uint8_t v=0;v<5;v++)if(j.health[v]){
        int8_t damage=(sleep?-11:-1)+stress+(j.sick[v]?5:0);
        if(hungry&&damage<5)damage=5;
        if(damage>=j.health[v]){death(v,hungry?9:j.sick[v]?j.sick[v]:8);return false;}
        j.health[v]=fit(j.health[v]-damage,1,100);
        if(j.sick[v]&&roll(100)<(sleep?35:4))j.sick[v]=0;
    }
    return true;
}

// Morning: how far the team will get today.
static void dawn(){
    uint8_t ground=j.target<=LARAMIE?18:12;
    int speed=ground+fit(j.stock[OX],0,10)-6+j.pace*4+roll(7)-3;
    if(j.sky==3||j.sky==4)speed-=6;
    if(!j.stock[OX])speed=2;
    stretch=fit(speed,1,99);
}
static uint16_t ahead(){
    uint16_t gone=uint16_t(stretch)*hour/DAY;
    return gone<j.left?j.left-gone:0;
}
// Where the wheels have to be for the landmark to come in from the left and stand
// in front of the team when the miles run out. Whole turns of every loop on top.
static uint16_t cue(){
    return 1536+peek(D(0,0,5,5,21,5,5,0,0,5,10,2,112,0,0,50,47,57)+j.target)*4-togo*DAY/stretch;
}
// Evening: the miles are behind them, everybody eats, and then things happen.
static void travel(){
    uint8_t was=j.sky,miles=fit(stretch,0,j.left);
    j.left-=miles;j.miles+=miles;
    hour=stretch=0;
    if(!day(false))return;
    if(!j.left){arrive();return;}
    if(j.sky!=was&&j.sky>=2&&j.sky<=4)effect(SFX_RAIN+j.sky-2);   // rain, a storm, snow
    uint8_t v=pick(),chance=roll(100);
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
    else if(!j.stock[FOOD]){effect(SFX_BAD);toast(T("NO FOOD LEFT. CAMP AND HUNT!"));return;}
    else return;
    logbook(note);
    word=TROUBLE;timer=0;
    // How each trouble makes itself known.
    effect(peek(D(SFX_COUGH,SFX_SPLIT,SFX_NEAR,SFX_OXBELL,SFX_FIRE,SFX_DAWN,SFX_MUD,SFX_GUST,SFX_THUNDER,SFX_PLOP,SFX_GUST,SFX_WHISTLE)+note));
}
// It has been said, now it is seen, and answered.
static void trouble(){
    enter(INCIDENT);
    uint8_t scene=note==BROKEN?15:note==THEFT?9:note==TORNADO?8:0;
    if(!scene||!premiere(scene))play(note==BERRIES||note==NEIGHBOR?18:note==ILL?12:9);
}
static void spend(uint8_t n){
    bool resting=mode==REST;
    while(n--)if(!day(true))return;
    if(!resting){onward();return;}
    camp();
    premiere(7);
    if(j.stock[FOOD]){
        effect(SFX_DAWN);toast(T("RESTED"));
    }
}
static void hunt(bool raid=false);
static void resolve(){
    // Every answer has its own sound. A death on the way still tolls over it.
    effect(peek((a?D(SFX_HEAL,SFX_HAMMER,SFX_COCK,SFX_OXBELL,SFX_BAD,SFX_GOOD,SFX_WHIP,SFX_CHOOSE,SFX_DAWN,SFX_DAWN,SFX_DAWN,SFX_GOOD)+note:
                   D(SFX_BAD,SFX_HAMMER,SFX_BAD,SFX_BAD,SFX_BAD,SFX_GOOD,SFX_WHIP,SFX_BACK,SFX_BAD,SFX_BAD,SFX_BAD,SFX_BACK)+note)));
    switch(note){
    case ILL:
        if(a&&j.stock[MEDS]){
            lose(MEDS,1);j.sick[victim]=0;
            answer(cause==5?T("Set the arm at dusk."):T("On the mend by dawn."));
        }else {effect(SFX_BAD);camp();}
        break;
    case BROKEN:
        if(a&&j.stock[part]){lose(part,1);onward();}
        else spend(j.job==1?1:3);
        break;
    case THEFT:
        if(a&&j.stock[SHOTS]>=3)hunt(true);
        else {lose(FOOD,75);answer(T("They took our flour."));}
        break;
    case LOST_OX:
        if(a)spend(2);
        else {lose(OX,1);onward();}
        break;
    case FIRE: lose(FOOD,40);lose(COATS,1);onward();break;
    case BERRIES: lose(FOOD,-25);onward();break;
    case STUCK:spend(3);break;
    case TORNADO:
        if(a)spend(2);
        else {lose(FOOD,50);lose(COATS,2);onward();}
        break;
    case BLIZZARD:
        if(a)spend(3);
        else {lose(OX,1);lose(MEDS,1);onward();}
        break;
    case WATER:
        if(a)spend(1);
        else {j.sick[pick()]=1;onward();}
        break;
    case NEIGHBOR:
        if(a){
            lose(FOOD,50);
            lose(MEDS,-1);
            answer(T("They gave us a spare tonic."));
        }else onward();
        break;
    default:onward();break;
    }
}


// Compass shooting. Walking turns the barrel. Holding A plants the hunter
// and snaps a shot when an animal enters the sight after the reload.
static int16_t px,py,endX,endY;
static int8_t ax,ay,mark;
static uint8_t load,meat;
static bool armed,raiding,striding;
static void animal(Target &t){
    t.v=roll(2)?1:-1;
    t.x=60+roll(200);              // out of sight for a while. The heavy ones take twice as long
    t.x=t.v>0?-28-t.x:155+t.x;
    t.y=50+roll(53);
    t.k=roll(4);t.down=0;
    if(t.k==2&&j.target>=PASS)t.k=3;
    if(t.k==3&&j.target<PASS)t.k=2;
}
static void hunt(bool raid){
    if(!j.stock[SHOTS]){effect(SFX_DRY);answer(T("No bullets. Try trading."));return;}
    if(!raid&&j.stock[FOOD]>=2000){effect(SFX_DENY);answer(T("No room in the wagon."));return;}
    enter(HUNT);if(raid)play(10);else premiere(14);
    // Far enough down the panel that his head is clear of the trees.
    px=64;py=88;ax=-1;ay=0;load=meat=0;mark=-1;armed=false;
    raiding=raid;
    if(raid){
        // They ride in out of the dark one after the other. The second comes
        // down across the clearing, so the barrel has to follow. The third comes
        // from the other side again.
        bool right=j.miles&1;
        critters[0]={-28,88,1,4,0};
        critters[1]={int16_t(right?155:-28),52,int8_t(right?-1:1),4,0};
        critters[2]={int16_t(right?-28:155),88,int8_t(right?1:-1),4,0};
        return;
    }
    for(auto &t:critters)animal(t);
    critters[0]={23,int16_t(j.kills?50+roll(52):86),1,1,0};
    critters[1].x=103;critters[1].y=52;
}
static void stalk(int8_t sx,int8_t sy){
    if(!(held&A_BUTTON))armed=true;
    bool fire=armed&&(held&A_BUTTON);
    striding=false;
    if(sx||sy){
        ax=sx;ay=sy;
        if(!fire&&!raiding){
            striding=true;
            if(anim%8==0)effect(SFX_STEP);
            px=fit(px+sx,8,119);
            py=fit(py+sy,48,106);
        }
    }
    if(load&&--load==6)effect(SFX_COCK);   // ready again as it closes
    mark=-1;
    int nearest=300,reachWagon=99;
    for(int i=0;i<3;i++){
        auto &t=critters[i];
        if(t.down){
            if(!--t.down){if(raiding)t.k=-1;else animal(t);}
            continue;
        }
        if(raiding){
            if(t.k<0)continue;
            if(timer>i*34){
                t.x+=t.v;
                if(t.y<py&&timer%3==0)t.y++;
            }
            reachWagon=fit(dist(t.x-px),0,reachWagon);
        }else{
            if(t.k<2||timer%2)t.x+=t.v;
            if(t.v>0?t.x>157:t.x< -30)animal(t);
        }
        if(t.x<0||t.x>127)continue;
        int x=t.x-px,y=t.y-py,d=x*ax+y*ay;
        int reach=peek(D(5,9,13,11,10)+t.k);
        if(d>=0&&d<nearest&&dist(x*ay-y*ax)<=reach*(ax&&ay?2:1)){
            mark=i;nearest=d;
        }
    }
    if(raiding&&meat<3&&timer%16==1)effect(reachWagon<48?SFX_NEAR:SFX_FAR);
    if(!load&&j.stock[SHOTS]&&meat<100&&(a||(fire&&mark>=0))){
        load=13;lose(SHOTS,1);
        effect(mark<0?SFX_SHOT:SFX_FELLED);
        endX=px+ax*128;endY=py+ay*128;
        if(mark>=0){
            auto &t=critters[mark];
            endX=t.x;endY=t.y;

            t.down=44;
            if(raiding)meat++;
            else{
                int result=t.k==0?8:t.k==1?57:100;
                meat=fit(meat+result,0,100);
                j.kills++;
            }
            mark=-1;
        }
    }
    if(raiding){
        if(meat==3){
            if(!load){effect(SFX_GOOD);answer(T("No more hoofbeats.\nThe wagon is safe."));}
        }else if(b||!j.stock[SHOTS]||reachWagon<13){
            lose(FOOD,75);effect(SFX_BAD);answer(T("They got our flour."));
            if(!b){hurt(pick(),18,8);}
        }
        return;
    }
    if(b||timer>=1000||((!j.stock[SHOTS]||meat==100)&&load==0)){
        meat=fit(meat,0,2000-j.stock[FOOD]);
        if(meat)logbook(GOT_GAME);
        lose(FOOD,-meat);
        effect(meat?SFX_GOOD:SFX_BAD);
        if(day(false)){
            answer(T("HUNT FINISHED"));
        }
    }
}

static uint8_t hazard(uint8_t method){
    if(method==2)return 2;
    uint8_t d=j.depth;
    if(!method)return d<=4?(j.target==BLUE_FORD?12:4):d<=6?32:90;
    return d<4?53:10+(j.sky==3?15:0)+(j.target==SNAKE?12:0);
}
// A ferry has other wagons waiting for it.
static uint8_t queue(){return 1+(j.day*7u+j.miles)%3;}
static void crossing(){
    if(row==3){
        if(day(true)){j.depth=fit(j.depth+roll(5)-3,j.target==GREEN?38:2,50);effect(SFX_DAWN);}
        return;
    }
    if(row==2){
        if(j.target==BLUE_FORD){effect(SFX_DENY);toast(T("CLOSED"));return;}
        if(j.target==SNAKE?j.stock[COATS]<guideFee():j.dollars<5){
            effect(SFX_DENY);toast(j.target==SNAKE?T("COATS?"):T("CASH?"));return;
        }
    }
    uint8_t method=row,risk=hazard(row);
    if(method==2&&j.target!=SNAKE)for(uint8_t n=queue();n--;)if(!day(true))return;
    if(!day(false))return;
    if(method==2){
        if(j.target==SNAKE)lose(COATS,guideFee());
        else j.dollars-=5;
    }
    cause=roll(100)<risk;
    enter(FERRY,method);play(6);
    effect(SFX_LAUNCH);
    // The first time they get over on their own wheels, the film is the crossing.
    if(!cause&&method<2&&premiere(2))timer=CROSSING-1;
}
static void landed(){
    logbook(cause?SWAMPED:CROSSED);
    depart(j.target==GREEN?SODA:j.target+1);
    if(cause){
        lose(FOOD,65);lose(SHOTS,15);lose(OX,1);
        answer(T("Wagon swamped! Lost one ox,\nup to 65 lb and 15 shots."));
        if(roll(5)==0)death(pick(),10);
        else hurt(pick(),20,10);
    }else {toast(T("ACROSS"));effect(SFX_GOOD);}
}

static int16_t boat;
static int8_t drift;
static uint8_t hits;
static void raft(){
    enter(RAFT);movie(10);
    boat=64*8;drift=hits=load=0;
    int y=-15;
    for(auto &t:rocks){t.x=27+roll(76);t.y=y;y-=37;}
}
static void steer(int8_t sx){
    if(timer<=52){if(a)timer=52;return;}
    if(timer==375)effect(SFX_LANDING);   // someone is ringing for him
    if(sx&&timer%14==0)effect(SFX_PADDLE);

    drift=fit(drift+sx*3,-17,17);
    if(!sx)drift=drift*7/8;
    boat=fit(boat+drift,23*8,94*8);   // the landing stage stays in sight beside him
    if(load)load--;   // white water after a blow
    for(auto &t:rocks){
        t.y+=2;
        if(t.y>127&&timer<348){t.y-=185;t.x=25+roll(78);}
        if(t.y>=86&&t.y<=87&&dist(t.x-boat/8)<18){
            effect(SFX_ROCK);hits++;lose(FOOD,40);lose(SHOTS,10);
            load=18;drift=t.x<boat/8?17:-17;   // it goes under the logs and throws them aside
            uint16_t now=timer;uint8_t v=pick();
            hurt(v,24,10);
            if(mode!=RAFT){
                if(!alive())return;
                mode=RAFT;timer=now;play(filmMusic(10));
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
        checkpoint(false);
        enter(ENDING,dock?1:2); movie(12);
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

static void adjustShop(int8_t step){
    if(row==NITEM)return;
    int total=j.stock[row]+step*unit(row),money=j.dollars-step*price(row);
    if(money<0||total>int(cap(row))||total<int(baseline[row])){
        effect(SFX_DENY);toast(money<0?T("CASH?"):total>int(cap(row))?T("FULL"):T("EMPTY"));return;
    }
    j.stock[row]=total;j.dollars=money;effect(SFX_COIN);
}
static void bargain(){
    // Coming back to the same camp on the same day gives the same deal.
    uint32_t key=(j.elapsed*73u+j.miles*101u+31u)*1597334677u;
    offer=(key>>22)%NITEM;
    want=(offer+1+(key>>14)%(NITEM-1))%NITEM;
    enter(TRADE);
}
static void proceed(){
    if(j.left){roll_out();return;}
    if(j.target==FINISH){enter(ENDING);return;}
    if(kind(j.target)==CHOICE)enter(FORK);
    else if(kind(j.target)==RIVER)enter(CROSS);
    else if(j.target==HOME&&!j.stock[OX]){effect(SFX_DENY);shop();}
    else depart(j.target+1);
}
static void choose(){
    if(j.target==DALLES){
        if(!row)raft();
        else if(j.dollars>=10){j.dollars-=10;depart(FINISH);}
        else effect(SFX_DENY);
    }else depart(j.target==PASS?(row?BRIDGER:GREEN):(row?WALLA:DALLES));
}
// Drift the lure into a lane, reel in short pulls. Deep fish fight longer.
static uint8_t hookX,hookY, strain, catchLB, lineLB;
static int poolX(uint8_t i){
    int x=(timer*(3-i)/2+i*57)%178;
    return i==1?152-x:x-25;
}
static void angling(int8_t sx){
    if(b||timer>=540||catchLB==100){
        lose(FOOD,-catchLB);
        if(catchLB)logbook(TROUT);
        effect(catchLB?SFX_GOOD:SFX_BAD);
        if(day(false)){
            answer(T("FISHING FINISHED"));
        }
        return;
    }
    bool reel=(held&A_BUTTON);
    hookX=fit(hookX+sx*2,36,119);   // the boat lies to the left of the line
    hookY=fit(hookY+(reel?-2:1),49,107);
    if(timer==1)effect(SFX_PLOP);
    if(reel&&hookY>49&&!(anim&3))effect(SFX_REEL);
    if(!lineLB){
        for(int i=0;i<3;i++)if(dist(hookX-poolX(i))<9&&dist(hookY-(64+i*20))<6){
            lineLB=9+i*12;
            strain=0;effect(SFX_BITE);
        }
    }else{
        strain=fit(strain+(reel?7:-12),0,100);
        if(strain==100){
            lineLB=0;hookY=49;effect(SFX_SNAP);toast(T("SNAP!"));
        }else if(hookY==49){
            catchLB=fit(catchLB+lineLB,0,100);lineLB=0;
            effect(SFX_LAND);
        }else if(strain>=70&&reel&&strain<77)effect(SFX_CREAK);
    }
}
static void campAction(){
    switch(row){
    case 0:proceed();break;
    case 1:enter(PARTY);break;
    case 2:hunt();break;
    case 3:rest=2;enter(REST);break;
    case 4:case 5:break;
    case 6:bargain();break;
    case 7:back=CAMP;enter(MAP,latest());break;
    case 8:enter(TALK);break;
    case 10:enter(DIARY);break;
    case 11:checkpoint(true);toast(T("SAVED"));effect(SFX_CLASP);break;
    case 12:mute();toast(T("AUDIO TOGGLED"));break;
    case 13:checkpoint(true);effect(SFX_CLASP);title();break;
    case 9:
        if(atPost())shop();
        else {enter(FISH);premiere(13);hookX=64;hookY=49;lineLB=catchLB=0;}
        break;
    }
}

static void update(uint8_t now){
    press=now&~held;
    repeatAge=now==held?repeatAge+1:0;
    held=now;
    a=press&A_BUTTON;b=press&B_BUTTON;
    int8_t sx=!!(held&RIGHT_BUTTON)-!!(held&LEFT_BUTTON);
    int8_t sy=!!(held&DOWN_BUTTON)-!!(held&UP_BUTTON);
    bool repeat=repeatAge==0||(repeatAge>=11&&repeatAge%3==2);
    dx=repeat?sx:0;dy=repeat?sy:0;
    sel=press&UP_BUTTON;
    anim++;
    if(film!=255){
        if(a||b||filmFrame>=reel.length){
            film=255;hush();
            if(mode==SIGN||mode==DRIVE)play(musicFor(j.target));
            if(mode==CAMP)play(3);
            if(mode==BOOK)play(1);
            if(a||b)effect(SFX_TICK);
            if(mode==CINEMA)enter(ARCHIVE,row);
        }
        return;
    }
    ++timer;
    if(noticeTicks)--noticeTicks;
    if(mode!=HUNT&&mode!=RAFT&&mode!=FISH&&mode!=FERRY){
        if(a||b)effect(a?SFX_CHOOSE:SFX_BACK);
        else if(mode==DRIVE?press:dx||dy)effect(mode==NAME?SFX_LETTER:leafing()&&mode!=BOOK&&mode!=STORY?SFX_PAGE:SFX_TICK);
    }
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
        if(a){enter(CINEMA,row);movie(row);}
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
            int8_t inc=dx?dx:1;
            if(row==5)j.job=looped(j.job+inc,3);
            else j.month=looped(j.month-2+inc,5)+2;
        }else if(a){
            if(row<5){edit=row;letter=0;enter(NAME);}
            else{
                j.dollars=stake();
                for(int i=0;i<NITEM;i++){
                    j.stock[i]=baseline[i]=0;
                    if(j.job==2&&i==FOOD)j.stock[i]=300;
                    else if(j.job==2&&i==COATS)j.stock[i]=5;
                    else j.stock[i]=peek2(W(6,500,60,8,3,1,1,1)+i*2);
                    j.dollars-=j.stock[i]/lot(i)*cost(i);
                }
                enter(SHOP,NITEM);
            }
        }
        break;
    case NAME:{
        auto s=j.names[edit];
        for(int i=0;i<6;i++)if(s[i]==0)s[i]=' ';
        if(dy){
            int8_t c=s[letter]==' '?26:s[letter]-'A';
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
            if(j.stock[OX]<2&&j.target==HOME){effect(SFX_DENY);row=0;break;}
            if(!j.target)depart(KANSAS);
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
            if(!j.stock[MEDS]||!j.health[row]||(!j.sick[row]&&j.health[row]==100)){effect(SFX_DENY);break;}
            lose(MEDS,1);j.sick[row]=0;j.health[row]=fit(j.health[row]+25,0,100);
            effect(SFX_HEAL);toast(T("HEALED"));
        }
        break;

    case DRIVE:
        if(word==ARRIVED){
            if(a||(b&&j.target==FINISH))look();else if(b)camp();
            break;
        }
        if(word==TROUBLE){
            if(timer>=64||(timer>12&&(a||b)))trouble();
            break;
        }
        if(b){camp();break;}
        if(sel){back=DRIVE;enter(MAP,latest());break;}
        if(press&(LEFT_BUTTON|RIGHT_BUTTON))chasing=!chasing;
        // How far it is to the next place is said before the whip cracks.
        if(word==LEAVING){
            if(timer>=90||(timer>12&&a)){word=ROLLING;effect(SFX_WHIP);}
            break;
        }
        brisk=(held&A_BUTTON)&&(a||brisk);
        if(held&DOWN_BUTTON){gait+=brisk?8:1;break;}
        if(!stretch)dawn();
        gait+=1+brisk;hour+=1+brisk;
        togo=ahead();
        if(!nigh&&togo<=32&&togo*2<=stretch*3){nigh=true;gait=cue();}
        // No two days are alike. The wheels make up the difference where nobody sees it.
        if(nigh&&(timer&1)&&gait!=cue())gait+=int16_t(cue()-gait)>0?1:-1;
        // They stop when they are there, and not in the evening.
        if(hour>=DAY||!togo)travel();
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
            if(j.stock[want]<lot(want)||j.stock[offer]+lot(offer)>cap(offer)){effect(SFX_DENY);break;}
            lose(want,lot(want));lose(offer,-lot(offer));
            logbook(TRADED);
            if(day(false)){effect(SFX_GOOD);camp();}
        }else if(sel&&day(false)){effect(SFX_DAWN);bargain();}
        break;
    case REST:
        rest=fit(rest+dx-dy,1,9);
        if(b)camp();else if(a)spend(rest);
        break;
    case SIGN:if(a)proceed();else if(b)camp();else if(sel)openStory(j.target);else if(dy>0){historySource=SIGN;enter(HISTORY,j.target);}break;
    case FORK:move(2);if(b)camp();else if(a)choose();break;
    case CROSS:move(4);if(b)camp();else if(a)crossing();break;
    case FERRY:

        if(timer==JOLT&&cause)effect(SFX_SWAMP);
        if(timer>=CROSSING)landed();
        break;
    case INCIDENT:
        if(a||b)resolve();
        break;
    case ANSWER:
        if(a||b){
            bool grave=message==T("DIED ON THE TRAIL");
            if(!alive())enter(EPITAPH);
            else onward();
            if(grave&&film==255)premiere(11);
        }
        break;
    case HUNT:stalk(sx,sy);break;
    case RAFT:steer(sx);break;
    case EPITAPH:
        move(4);
        if(a){
            auto &k=j.keepsake;
            k.grave=j.miles;k.ash=row;memcpy(k.lost,j.names[0],7);
            checkpoint(false);effect(SFX_CHISEL);enter(ENDING);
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
