// Everything the player sees. The panel is page-major, one byte is a column of
// eight pixels, and type sits on a grid of 32 by 8 cells. A cell is one byte:
// AT(column,row), and screen+cell*4 is where it starts.
//
// Pages of type are cards on the FX chip. The packer compiles the PAGE() lines
// below. Each string is one entry:
//   "x,y TEXT"          type, \n continues below
//   "x,y {j.miles}"     a number, right aligned to x
//   "x,y {ITEMS:want}"  an entry of a table, or of {THIS|THAT:flag}
//   "~y"                a black on white row
#define AT(x,y) uint8_t((y)*32+(x))
static const uint8_t alphabet[] PROGMEM={GLYPHS};
struct Bound {const void *at;uint8_t size;};
static const Bound bound[] PROGMEM={BOUND};

// Type is laid over what is there, so it reads on black and on white alike.
static void glyph(uint8_t at,uint8_t ch){
    uint8_t *p=screen+at*4;
    const uint8_t *letter=alphabet+3*(ch-32);
    for(uint8_t i=3;i--;)*p++^=pgm_read_byte(letter++);
}
static uint8_t print(uint8_t at,const char* s){
    while(*s)glyph(at++,*s++);
    return at;
}
static uint16_t text(uint8_t at,uint16_t p){
    uint8_t row=at;
    seek(p);
    while(uint8_t v=next()){
        ++p;
        if(v=='\n')at=row+=32;
        else glyph(at++,v);
    }
    stop();
    return p+1;
}
static uint16_t item(uint16_t table,uint8_t index){return peek2(table+index*2);}
static void leaf(uint8_t at,uint16_t table,uint8_t index){text(at,item(table,index));}
static void num(uint8_t at,uint16_t n){
    do {glyph(at--,'0'+n%10);n/=10;}while(n);
}
static void flip(uint8_t *p,uint8_t w){
    do{*p=~*p;++p;}while(--w);
}
static void bar(uint8_t y){flip(screen+y*128,128);}
static void card(uint16_t p){
    for(;;){
        struct{uint8_t at,op,var;uint16_t table;}__attribute__((packed)) e;
        fetch(p,&e,5);
        if(e.at==255)return;
        if(e.op>3){p=text(e.at,p+1);continue;}
        p+=e.op==3?3:e.op==1?4:5;
        if(e.op==3){bar(e.at>>5);continue;}
        Bound b;
        memcpy_P(&b,bound+e.var,sizeof b);
        uint16_t v=b.size==1?*(const uint8_t*)b.at:*(const uint16_t*)b.at;
        if(e.op==1)num(e.at,v+int8_t(e.table));
        else leaf(e.at,e.table,v);
    }
}
static void banner(uint16_t name){
    text(AT(1,0),name);bar(0);
}
static void pixel(int16_t x,int16_t y,bool white){
    if(uint16_t(x)>127||uint16_t(y)>63)return;
    uint8_t &p=screen[128u*(uint8_t(y)>>3)+x],m=1;
    for(uint8_t i=y&7;i;--i)m<<=1;
    if(white)p|=m;else p&=~m;
}

// Unspool one frame of a reel. The format is described in tools/reel.py.
// Earlier footage on the chip is the dictionary, so this uses no work memory.
static uint32_t unspool(uint32_t p,uint8_t *s,uint16_t n){
    uint8_t *end=s+n;
    seek(p);
    while(s<end){
        uint8_t op=next(),k=(op&63)+1;
        uint32_t at=p++;
        if(op<64)s+=k;
        else if(op<128){
            p+=k;
            do *s++=next();while(--k);
        }else if(op<192){
            uint8_t v=op&32?255:0;
            k=(op&31)+2;
            do *s++=v;while(--k);
        }else{
            uint16_t back=next();back|=uint16_t(next())<<8;
            stop();
            p+=2;k+=3;
            seek(at-back);
            do *s++=next();while(--k);
            stop();
            seek(p);
        }
    }
    stop();
    return p;
}
// A loop can be entered at any frame. It is drawn on a cleared panel.
static void loop(uint8_t id,uint16_t f){
    struct{uint32_t at;uint16_t frames;uint8_t page,pages;}l;
    fetch(LOOPS+id*8,&l,8);
    uint32_t p=0;
    fetch(l.at+(f%l.frames)*3,&p,3);
    unspool(p,screen+l.page*128,l.pages*128);
}
static void still(uint8_t id){loop(id,anim);}

// Masked sprites of any size, straight from the chip to the playfield. Rows 0
// and 7 belong to the type. Each column is a byte of mask, then one of light.
static void ink(uint8_t page,uint8_t x,uint8_t mask,uint8_t light){
    if(uint8_t(page-1)>5)return;
    uint8_t *p=screen+page*128+x;
    *p=(*p&~mask)|light;
}
static void stamp(uint8_t id,uint8_t frame,int16_t x,int16_t y){
    struct{uint32_t at;uint8_t w,pages,ox,oy;}s;
    fetch(SPRITES+id*8,&s,8);
    x-=s.ox;y-=s.oy;
    seek(s.at+uint32_t(uint16_t(s.w*s.pages)*2)*frame);
    uint8_t shift=1;
    for(uint8_t i=y&7;i;--i)shift<<=1;
    uint8_t page=y>>3;
    do{
        for(uint8_t i=0;i<s.w;++i){
            uint16_t m=next()*shift,v=next()*shift;
            uint16_t c=x+i;
            if(m&&c<128){
                ink(page,c,m,v);
                ink(page+1,c,m>>8,v>>8);
            }
        }
        ++page;
    }while(--s.pages);
    stop();
}

// Words over the road, on a card held up under the wagon. It covers the ground only.
static void placard(uint8_t page){
    uint8_t *p=screen+page*128-127;
    for(uint8_t i=126;i--;++p)*p=(*p&31)|(!i||i==125?224:32);
    for(p+=2;p<screen+896;p+=2)for(uint8_t i=126;i--;++p)
        *p=!i||i==125?255:p>=screen+768?128:0;
}
static void caption(){
    if(word==LEAVING){
        placard(5);
        text(AT(1,5),T("FROM"));leaf(AT(6,5),PLACES,latest());
        uint8_t at=AT(2,6)+(j.leg>99);
        num(at,j.leg);text(at+2,T("MILES TO"));leaf(at+11,PLACES,j.target);
    }else if(word==ARRIVED){
        placard(5);
        text(AT(1,5),T("YOU ARE NOW AT"));leaf(AT(1,6),PLACES,j.target);
        text(AT(18,5),T(" LOOK AROUND?"));text(AT(19,6),j.target==FINISH?T("       A YES"):T("A YES B CAMP"));
    }else if(word==TROUBLE){
        placard(6);
        uint8_t at=AT(2,6);
        if(note==ILL)leaf(print(at,j.names[victim])+1,AILS,cause);
        else{leaf(at,NEWS,note);if(note==BROKEN)leaf(at+13,ITEMS,part);}
    }
}
static void road(){
    bool scouting=mode==SCOUT;
    uint8_t site=scouting?row:j.target,sky=scouting?forecast:j.sky;
    bool wild=sky>=2&&sky<=4;
    if(mode==DRIVE){
        togo=ahead();spirits=grade();
        // Out of sight of the landmark they cross open prairie, high plains, desert or woods.
        // Rain and snow hide the country and have pictures of their own there. A landmark
        // stands through any weather, with the rain in front of it.
        if(!nigh)site=peek(D(18,18,18,18,18,18,19,19,7,7,20,20,20,20,14,14,14,14)+site);
        loop(wild&&!nigh?LOOP_WEATHER+(sky==4)*2+!chasing:
            site>17?LOOP_OPEN+(site-18)*2+chasing:
            chasing?LOOP_CHASE+site:LOOP_SIDE+site*2+1,gait);
        wild=wild&&nigh;
    }else still(LOOP_SIDE+site*2+(mode!=SIGN));
    if(wild){
        // Rain is a slanted stroke, snow a flake that drifts.
        for(uint8_t i=0;i<24;i++){
            uint8_t x=(i*71-anim)&127,y=uint8_t(i*43+anim*(sky==4?1:3))%44+9;
            pixel(x,y,true);pixel(x+1,y,sky==4);
            pixel(x-1,y+1,sky!=4);
            if(sky!=4)pixel(x-1,y+2,true);
        }
    }
    if(mode==DRIVE)caption();
}
// Ground runs back from the camera, so a step away is half a step up the panel.
static uint8_t facing(){return peek(D(3,2,1,4,0,0,5,6,7)+(ay+1)*3+ax+1);}
static void beast(Target &t){
    if(t.k<0)return;
    // Hit, then down in the grass. The heavy ones gallop slower.
    uint8_t f=t.down?(t.down>36?6:7):(anim>>(1+(t.k>1&&t.k<4)))%6;
    stamp(SPRITE_BEAST+t.k*2+(t.y>=76),f+(t.v<0?0:8),t.x,t.y/2+7);
}
static void hunting(){
    loop(LOOP_FIELD+raiding,anim);
    for(auto &t:critters)if(t.y<py)beast(t);
    uint8_t pose=load>9?5:4;
    if(striding)pose=(anim>>2)&3;
    stamp(SPRITE_HUNTER,facing()*6+pose,px,py/2+7);
    for(auto &t:critters)if(t.y>=py)beast(t);
    // A two-tone sight shows against both snow and night.
    uint8_t clear=ax?0:11;   // starts beyond the muzzle, or his hat, or his boots
    for(uint8_t i=19+clear;i<=(load>10?90:31)+clear;i+=ax?2:4){
        int16_t x=px+ax*i,y=(py+ay*i)/2-8;
        if(load>10&&(ax*(endX-x)<0||ay*(endY/2-y)<0))break;
        if(y>=8&&y<55){
            pixel(x,y,true);pixel(x,y+1,false);
        }
    }
    if(mark>=0){
        Target &t=critters[mark];
        for(int8_t n=-3;n<=3;n++){
            uint8_t y=t.y/2-15+(n<0?-n:n);
            pixel(t.x+n,y>8?y:8,true);pixel(t.x+n,(y>8?y:8)+1,false);
        }
    }
}
static void fishing(){
    loop(LOOP_FIELD+2,anim);
    // The one on the line has left the others.
    for(uint8_t i=0;i<3;i++)if(lineLB!=9+i*12)stamp(SPRITE_FISH+i,(anim>>2)&3,poolX(i),32+i*10);
    uint8_t end=hookY/2;
    // White between two black edges, it shows in the deep and across a shaft of light.
    for(uint8_t y=19;y<=end;y++)for(uint8_t i=0;i<3;i++)pixel(hookX-1+i,y,i==1);
    stamp(SPRITE_ANGLER,lineLB?2+((anim>>2)&1):(anim>>4)&1,hookX,24);
    if(lineLB){
        stamp(SPRITE_FISH+(lineLB-9)/12,4+((anim>>1)&1),hookX,end);
        memset(screen+928,255,strain*9/10);
    }else{
        for(uint8_t i=0;i<20;i++)pixel(hookX-1+i%5,end-2+i/5,i==6||i==11||i==13||i==17);
    }
}
// The river runs into the distance. SCALE holds 64ths for each step upstream.
static void afloat(uint8_t id,uint8_t wash,int16_t x,int16_t y){
    if(y<-60||y>110)return;
    uint8_t s=peek(SCALE+y+60);
    uint8_t size=peek(SIZES+y+60);
    // Everything spreads from the middle of the river, and once it is level
    // with the raft from the raft, so that it slips by on its own side.
    int16_t eye=y<86?64:boat/8;
    stamp(id,wash?size*3+(anim>>2)%3:size,eye+(x-eye)*s/64,20+(s*30u)/64);
}
static void rapids(){
    loop(LOOP_FIELD+3,anim);
    // Far rocks first.
    for(int16_t band=-60;band<112;band+=2)
        for(auto &r:rocks)if((r.y&~1)==band)afloat(SPRITE_ROCK,1,r.x,r.y);
    if(timer>=316)afloat(SPRITE_DOCK,0,160,int16_t(timer)-356);
    uint8_t lean=drift<-6?0:drift>6?2:1;
    stamp(SPRITE_RAFT,lean*4+((anim>>2)&3),boat/8,54);
    if(load)stamp(SPRITE_SPLASH,(18-load)/3,boat/8,54);
}

PAGE(TITLE)
PAGE(GUIDE,"1,0 FIELD GUIDE","26,0 {row+1}","28,0 /5","~0","1,1 {GUIDES:row}","1,7 < > TURN PAGE         B BACK")
PAGE(ARCHIVE,"1,0 PICTURE SHOW","25,0 {row+1}","27,0 /16","~0","1,6 {FILMNAMES:row}","1,7 < > PICK    A PLAY    B BACK")
PAGE(JUKEBOX,"1,0 SONGBOOK","25,0 {row+1}","27,0 /20","~0","1,6 {SCORENAMES:row}","1,7 < > PLAY    A MUTE    B BACK")
PAGE(RESUME,"1,0 THE WAGON BOOK","~0","2,2 {PLACES:j.target}","23,2 {j.miles}","25,2 MI","2,4 RESUME TRIP\nNEW PARTY")
PAGE(BOOK,"1,0 1\n2\n3\n4\n5","1,5 JOB","8,5 {JOBS:j.job}","21,5 $","1,6 LEAVE","8,6 {MONTHS:j.month}","12,6 1848","1,7 OUTFIT WAGON               A")
PAGE(NAME,"1,0 TRAVELER / UP DOWN TO EDIT","~0","2,6 < > POSITION       A DONE")
PAGE(SHOP,"1,0 OUTFITTERS              $","30,0 {j.dollars}","~0","1,1 {*ITEMS 0-4}","17,1 {*ITEMS 4-8}",
    "13,1 {j.stock[0]}","13,2 {j.stock[1]}","13,3 {j.stock[2]}","13,4 {j.stock[3]}",
    "29,1 {j.stock[4]}","29,2 {j.stock[5]}","29,3 {j.stock[6]}","29,4 {j.stock[7]}")
PAGE(ADVICE,"1,0 {ITEMS:row}","~0","1,2 {TIPS:row}","1,6 < > BUY / UNDO       B BACK")
PAGE(CAMP,"1,0 CAMP","7,0 {PLACES:j.target}","30,0 {j.miles}","~0","1,1 {*CAMPS 0-4}","1,5 {PACES:j.pace}","13,5 >","1,6 {DIETS:j.diet}","13,6 >",
    "1,7 {*CAMPS 6-7}","17,1 {*CAMPS 7-9}","17,4 {*CAMPS 10-14}")
PAGE(PARTY,"1,0 PARTY    HP    A TREAT   RX","30,0 {j.stock[MEDS]}","~0","1,6 OX    LB      SHOT      $",
    "5,6 {j.stock[OX]}","13,6 {j.stock[FOOD]}","23,6 {j.stock[SHOTS]}","30,6 {j.dollars}",
    "1,7 COAT     WHEEL   AXLE   POLE","8,7 {j.stock[COATS]}","16,7 {j.stock[WHEEL]}","23,7 {j.stock[AXLE]}","30,7 {j.stock[TONGUE]}")
PAGE(DRIVE,"1,0 {PLACES:j.target}","27,0 {togo}","29,0 MI","1,7 {j.day}","3,7 {MONTHS:j.month}","7,7 {WEATHER:j.sky}","13,7 {HEALTH:spirits}","21,7 {j.stock[FOOD]}","22,7 LB","26,7 B CAMP")
PAGE(SIGN,"1,0 {PLACES:j.target}","22,0 ARRIVED","~0","1,7 A GO  B CAMP UP STORY DN NOTES")
PAGE(SCOUT,"1,0 {PLACES:row}","23,0 {WEATHER:forecast}","1,7 < > LOOKOUT    A SKY    B MAP")
PAGE(HUNT,"1,0 {HUNT|NIGHT WATCH:raiding}","20,0 {j.stock[SHOTS]}","22,0 SHOTS","~0","3,7 {meat}","5,7 {LB|/ 3 RIDERS:raiding}","16,7 A FIRE   B END")
PAGE(FISH,"1,0 TROUT","12,0 {catchLB}","14,0 LB","29,0 S","~0")
PAGE(FERRY,"1,0 {PLACES:j.target}","~0")
PAGE(RAFT,"1,0 COLUMBIA","24,0 {hits}","26,0 HITS","~0")
PAGE(MAP,"1,0 {PLACES:row}","1,7 UP SCOUT  DN HISTORY  A READ")
PAGE(HISTORY,"1,0 {PLACES:row}","~0","1,1 {LEAVES:row}","1,7 < > TRAIL NOTES       B BACK")
PAGE(TALK,"1,7 A JOURNAL              B BACK","~7")
PAGE(STORY)
PAGE(DIARY)
PAGE(CINEMA)
PAGE(TRADE,"1,0 AT THE WAGON CIRCLE","~0","2,2 GIVE","15,2 {ITEMS:want}","2,3 TAKE","15,3 {ITEMS:offer}","2,6 UP WAIT ONE DAY","2,7 A TRADE / 1 DAY      B BACK")
PAGE(REST,"1,0 UNDER THE STARS","~0","2,3 REST FOR       DAYS","14,3 {rest}","2,5 FOOD NEEDED        LB","2,7 < > DAYS    A REST   B BACK")
PAGE(FORK,"1,0 {PLACES:j.target}","~0","1,2 WHICH WAY?","1,7 $","6,7 {j.dollars}","20,7 B CAMP")
PAGE(CROSS,"1,0 {PLACES:j.target}","~0","1,1 DEPTH      FT        RISK")
PAGE(INCIDENT,"1,0 {EVENTS:note}","~0","2,6 {OPTIONS:note}")
PAGE(ANSWER,"1,0 TRAIL JOURNAL","~0","2,7 A CONTINUE")
PAGE(EPITAPH,"1,0 WHAT SHALL THE STONE SAY?","~0","2,2 {*GRAVES}")
PAGE(ENDING,"~0","2,7 A CLOSE THE BOOK")
PAGE(RECORDS,"~0")

static void draw(){
    if(film!=255){
        // The reel builds each frame on the last, starting from black.
        if(!filmFrame++)memset(screen,0,1024);
        reel.at=unspool(reel.at,screen,1024);
        return;
    }
    memset(screen,0,1024);
    uint8_t site=j.target;
    // Pictures first, type over them.
    switch(mode){
    case TITLE:
        loop(LOOP_TITLE,anim);memset(screen+896,0,128);
        text(AT(1,7),(timer/120)&1?T("< FILMS    UP BEST    MUSIC >"):T("A  HIT THE TRAIL      B  HELP"));
        break;
    case ARCHIVE:loop(LOOP_POSTER,row);break;
    case JUKEBOX:still(LOOP_FIRE);break;
    case BOOK:
        still(LOOP_BOOK);
        for(uint8_t i=0;i<5;i++)print(AT(4,i),j.names[i]);
        num(AT(26,5),stake());bar(row);break;
    case NAME:
        print(AT(12,3),j.names[edit]);
        flip(screen+3*128+(12+letter)*4-1,5);break;
    case SHOP:
        if(row<8){
            card(CARD("1,5 LOT      COST $       B TIPS","1,6 < UNDO     BUY >     A BUY"));
            num(AT(7,5),unit(row));num(AT(18,5),price(row));
            flip(screen+128+(row&3)*128+(row&4)*16,64);
        }else{text(AT(1,5),T("UP / DOWN TO CHANGE SUPPLIES"));bar(7);}
        text(AT(2,7),site?T("RETURN TO CAMP            A"):T("HIT THE TRAIL             A"));
        break;
    case CAMP:
        text(AT(17,3),atPost()?T("STORE"):T("FISH"));
        flip(screen+128+(row%7)*128+row/7*64,64);
        break;
    case PARTY:
        for(uint8_t i=0;i<5;i++){
            uint8_t at=AT(1,1)+i*32,hp=j.health[i];
            print(at,j.names[i]);num(at+10,hp);
            leaf(at+13,SICK,hp?j.sick[i]:j.dead[i]);
            if(!hp)text(at+25,T("DEAD"));
        }
        bar(row+1);break;
    case DRIVE:case SCOUT:case SIGN:road();break;
    case HUNT:hunting();break;
    case FISH:
        fishing();num(AT(28,0),(570-timer)/31);
        text(AT(1,7),lineLB?T("STRAIN"):T("< > MOVE   A REEL    B RETURN"));break;
    case FERRY:
        // Each way over looks like itself: the ferry, the ford or the caulked wagon.
        loop(LOOP_FIELD+4+(row+1)%3*2+cause,timer);
        text(AT(1,7),cause&&timer>JOLT?T("TAKING ON WATER!"):row==2?T("THE FERRY PUTS OUT"):row?T("FLOATING ACROSS"):T("FORDING THE RIVER"));break;
    case RAFT:
        rapids();
        text(AT(2,7),timer>=375?T("     DOCK ON THE RIGHT >>>"):T("< > STEER   AVOID THE ROCKS"));break;
    case MAP:
        loop(LOOP_CHART,row);
        if(j.visited&(1UL<<row))text(AT(23,0),T("VISITED"));
        break;
    case TALK:{
        uint8_t i=latest();
        loop(LOOP_LETTER,i);text(AT(2,4),chapter(i));break;
    }
    case STORY:{
        uint16_t p=chapter(location);uint8_t choice=remembered(location);
        banner(p+96);
        if(choice){
            text(AT(2,2),p+310+(choice-1)*96);text(AT(1,7),T("A CLOSE"));
        }else{
            text(AT(2,1),p+126);text(AT(2,6),p+250);text(AT(2,7),p+280);bar(6+row);
        }
        break;
    }
    case DIARY:
        for(uint8_t i=0;i<8;i++){
            uint8_t e=j.bookEvent[i],at=i*32;if(!e)continue;
            num(at+4,j.bookMiles[i]);text(at+6,T("MI"));
            if(e>32)leaf(at+10,PLACES,e-33);else leaf(at+10,EVENTS,e-1);
        }
        break;
    case TRADE:num(AT(12,2),lot(want));num(AT(12,3),lot(offer));break;
    case REST:num(AT(19,5),rest*alive()*(3-j.diet));break;
    case FORK:{
        uint8_t k=site==PASS?0:site==BLUES?2:4;
        leaf(AT(2,4),FORKS,k);leaf(AT(2,5),FORKS,k+1);bar(4+row);break;
    }
    case CROSS:
        num(AT(8,1),j.depth/2);text(AT(9,1),j.depth&1?T(".5"):T(".0"));
        for(uint8_t i=0;i<4;i++){
            uint8_t at=AT(2,3)+i*32;
            if(i==2&&site==SNAKE){text(at,T("GUIDE    COATS"));num(at+7,guideFee());}
            else leaf(at,FERRYOPT,i);
            if(i==2&&(site==GREEN||site==KANSAS)){num(at+12,queue());text(at+14,queue()>1?T("DAYS"):T("DAY"));}
            if(i==2&&site==BLUE_FORD)text(at+19,T("CLOSED"));
            else if(i<3){num(at+22,hazard(i));text(at+23,T("%"));}
        }
        bar(3+row);break;
    case INCIDENT:{
        still(LOOP_INCIDENT+note);
        const uint8_t at=AT(2,1);
        if(note==ILL){print(at,j.names[victim]);leaf(at+9,SICK,cause);}
        else if(note==BROKEN){leaf(at,ITEMS,part);num(at+14,j.stock[part]);text(at+16,T("SPARE"));}
        else if(note==GRAVE){print(at,j.keepsake.lost);leaf(at+9,GRAVES,j.keepsake.ash);}
        else {leaf(at,PLACES,site);num(at+24,j.miles);text(at+26,T("MI"));}
        break;
    }
    case ANSWER:
        text(AT(2,2),message);
        if(message==T("DIED ON THE TRAIL")){print(AT(2,4),j.names[victim]);leaf(AT(11,4),SICK,cause);}
        if(message==T("HUNT FINISHED")||message==T("FISHING FINISHED")){
            num(AT(5,4),message==T("HUNT FINISHED")?meat:catchLB);text(AT(7,4),T("LB / ONE DAY"));
        }
        break;
    case RESUME:bar(4+row);break;
    case EPITAPH:bar(2+row);break;
    case ENDING:
        text(AT(1,0),alive()?T("OREGON CITY"):T("THE TRAIL ENDS"));
        if(breakdown){
            card(CARD("2,2 OXEN      CASH      FOOD","9,2 {j.stock[OX]}","20,2 {j.dollars}","30,2 {j.stock[FOOD]}","2,4 {JOBS:j.job}","13,4 X","15,4 {j.job+1}"));
        }else{
            card(CARD("2,2 DAYS          MILES\nSURVIVORS     SCORE","12,2 {j.elapsed}","26,2 {j.miles}"));
            num(AT(12,3),alive());num(AT(26,3),score());
            if(row)text(AT(2,4),row==1?T("MADE THE DOCK"):T("MISSED THE DOCK"));
        }
        if(alive())text(AT(2,6),T("UP EPILOGUE    < > LEDGER"));
        break;
    case RECORDS:
        if(breakdown){
            card(CARD("1,0 TRAIL STAMPS       < > SCORES","3,1 {*STAMPS 0-6}","19,1 {*STAMPS 6-12}","1,7 + EARNED ON A WINNING JOURNEY"));
            for(uint8_t i=0;i<12;i++)
                glyph(AT(1,1)+i%6*32+i/6*16,j.stamps&(1u<<i)?'+':'-');
            break;
        }
        text(AT(1,0),T("TEN BEST            < > STAMPS"));
        for(uint8_t i=0;i<10;i++){
            uint8_t at=AT(1,2)+i%5*32+i/5*16;
            Entry &e=j.keepsake.hall[i];
            num(at+1,i+1);
            for(uint8_t n=0;n<3;n++)if(e.initials[n])glyph(at+3+n,e.initials[n]);
            num(at+12,e.score);
        }
        break;
    default:break;
    }
    card(item(PAGES,mode));
    if(noticeTicks){
        memset(screen+896,0,128);text(AT(1,7),notice);bar(7);
    }
}
