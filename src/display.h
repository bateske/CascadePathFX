// Pixel addresses on the panel are page-major. Type sits on an eight-row grid.
static const uint8_t alphabet[] PROGMEM={GLYPHS};
static void glyph(uint8_t x,uint8_t y,uint8_t ch){
    if(x>=32||y>=8)return;
    if(ch>=97)ch-=32;
    if(ch<32||ch>=96)return;
    uint8_t *p=screen+128u*y+x*4;
    const uint8_t *letter=alphabet+3*(ch-32);
    for(uint8_t i=0;i<3;i++)*p++=pgm_read_byte(letter++);
}
static void print(uint8_t x,uint8_t y,const char* s){
    while(*s)glyph(x++,y,*s++);
}
static void text(uint8_t x,uint8_t y,uint16_t p){
    uint8_t c=x;
    for(;;){
        uint8_t buf[32];
        fetch(p,buf,32);p+=32;
        for(uint8_t v:buf){
            if(!v||y>7)return;
            if(v=='\n'){c=x;++y;}
            else glyph(c++,y,v);
        }
    }
}
static uint16_t item(uint16_t table,uint8_t index){
    uint16_t p;fetch(table+index*2,&p,2);return p;
}
static void num(uint8_t right,uint8_t y,uint16_t n){
    do {glyph(right--,y,'0'+n%10);n/=10;}while(n);
}
static void invert(uint8_t y,uint8_t x=0,uint8_t w=128){
    uint8_t *p=screen+y*128u+x;
    while(w--){*p=~*p;++p;}
}
static void banner(uint16_t name){
    text(1,0,name);invert(0);
}
static void button(uint8_t y,uint16_t p,uint8_t id){
    text(2,y,p);if(row==id)invert(y);
}
static void pixel(int x,int y,bool white){
    if(uint16_t(x)>127||uint16_t(y)>63)return;
    uint8_t &p=screen[128u*(y>>3)+x],m=1<<(y&7);
    if(white)p|=m;else p&=~m;
}
static void wagon(int x,int y,int frame){
    uint32_t p=uint32_t(WAGON)+(frame&15)*384u;
    uint8_t mask[64],pixels[64];
    for(uint8_t r=0;r<3;r++){
        fetch(p,mask,64);fetch(p+192,pixels,64);p+=64;
        for(uint8_t i=0;i<64;i++){
            if(x+i<0||x+i>=128)continue;
            uint8_t *dst=screen+128u*((y>>3)+r)+x+i;
            uint16_t m=uint16_t(mask[i])<<(y&7),v=uint16_t(pixels[i]&mask[i])<<(y&7);
            dst[0]=(dst[0]&~m)|v;
            if((y&7)&&dst<screen+896)dst[128]=(dst[128]&~(m>>8))|(v>>8);
        }
    }
}
static void actor(int x,int y,uint8_t id,bool flip=false){
    uint8_t img[64];
    fetch(uint32_t(ACTORS)+uint16_t(id*8+flip*4+((anim>>2)&3))*64,img,64);
    for(uint8_t i=0;i<32;i++){
        uint8_t m=img[i],v=img[i+32];
        int yy=y-8+(i&16)/2;
        while(m){
            if((m&1)&&yy>=8&&yy<56)pixel(x-8+(i&15),yy,v&1);
            yy++;m>>=1;v>>=1;
        }
    }
}
static void field(uint8_t id){
    fetch(uint32_t(FIELDS)+(id*64u+(anim&63))*768UL,screen+128,768);
}
static void scene(uint8_t id,uint8_t index){
    uint32_t base;fetch(FILMS+4*id,&base,4);
    fetch(base+index*1024UL,screen,1024);
}
static void road(){
    bool scouting=mode==SCOUT,driving=mode==DRIVE;
    int site=scouting?row:j.target;
    int sky=scouting?forecast:j.sky;
    if(driving&&chasing){
        fetch(CHASE+uint32_t(site*192u+((anim>>1)%192))*768,screen+128,768);
    }else{
        uint16_t i=((site*2+(driving||scouting))*256u)+phaseOfDay();
        fetch(LAND+i*768UL,screen+128,768);
        wagon(31,32,driving||scouting?anim>>1:0);
    }
    if(sky>=2&&sky<=4){
        for(uint8_t i=0;i<24;i++){
            uint8_t x=(i*71-anim)&127,y=(uint8_t(i*43+anim*(sky==4?1:3))%44)+9;
            pixel(x,y,true);pixel(x+1,y,false);
            if(sky!=4){pixel(x-1,y+1,true);pixel(x-1,y+2,true);}
        }
    }
    text(1,0,item(PLACES,site));
    if(mode==SIGN){
        text(22,0,T("ARRIVED"));invert(0);
        text(0,7,T("A GO  B CAMP  UP STORY  DN NOTES"));
    }else if(scouting){
        text(23,0,item(WEATHER,sky));text(1,7,T("< > LOOKOUT    A SKY    B MAP"));
    }else{
        num(27,0,j.left);text(29,0,T("MI"));
        num(2,7,j.day);text(4,7,item(MONTHS,j.month));
        text(9,7,item(WEATHER,sky));
        num(20,7,j.stock[FOOD]);text(21,7,T("LB"));
        text(25,7,T("B CAMP"));
    }
}
static void action(){
    if(mode==HUNT){
        field(raiding);
        for(auto &t:critters)if(t.k>=0)actor(t.x,t.y/2,t.k,t.v<0);
        actor(px,py/2,5,ax>0);
        // Keep a two-tone sight visible against both brush and sky.
        for(int i=4;i<=(load>10?27:12);i++){
            int x=px+ax*i,y=(py+ay*i)/2;
            if(y>=8&&y<55){
                pixel(x+(ax==0),y+!!ax,true);pixel(x,y,false);
            }
        }
        if(load>=9&&endX>=0&&endX<128){
            int radius=15-load;
            for(int i=-1;i<2;i++)for(int k=-1;k<2;k++){
                int y=endY/2+radius*k;
                if(y>8&&y<55)pixel(endX+radius*i,y,raiding);
            }
        }
        if(mark>=0){
            Target &t=critters[mark];
            for(int n=-2;n<=2;n++)pixel(t.x+n,t.y/2-8,true);
        }
        text(1,0,raiding?T("NIGHT WATCH"):T("HUNT"));num(20,0,j.stock[SHOTS]);text(22,0,T("SHOTS"));
        num(3,7,meat);text(5,7,raiding?T("/ 3 RIDERS"):T("LB"));text(16,7,T("A FIRE   B END"));
    }else if(mode==FISH){
        field(2);
        for(int i=0;i<3;i++)actor(poolX(i),32+i*10,6,i==1);
        for(int y=19;y<=hookY/2;y++)pixel(hookX,y,true);
        if(lineLB)actor(hookX,hookY/2,6);
        else {pixel(hookX+1,hookY/2,true);pixel(hookX+2,hookY/2-1,true);}
        text(1,0,T("TROUT"));num(12,0,catchLB);text(14,0,T("LB"));
        num(28,0,(570-timer)/31);glyph(29,0,'S');
        if(lineLB){text(1,7,T("STRAIN"));memset(screen+928,255,strain*9/10);}
        else text(1,7,T("< > MOVE   A REEL    B RETURN"));
    }else if(mode==FERRY){
        field(4);wagon(98-int(timer)*2,24+(cause&&timer>40?8:0),0);
        text(1,0,item(PLACES,j.target));text(1,7,cause&&timer>40?T("TAKING ON WATER!"):T("HOLD TIGHT..."));
    }else{
        field(3);
        for(auto &r:rocks)actor(r.x,r.y/2,7);
        actor(boat/8,44,8);
        text(1,0,T("COLUMBIA"));num(24,0,hits);text(26,0,T("HITS"));
        if(timer>=375){
            for(int y=38;y<55;y+=4)memset(screen+(y>>3)*128+112,0xaa,16);
            text(7,7,T("DOCK ON THE RIGHT >>>"));
        }else text(2,7,T("< > STEER   AVOID THE ROCKS"));
    }
    invert(0);
}
static void draw(){
    if(film!=255){scene(film,filmFrame);return;}
    memset(screen,0,1024);
    int site=j.target;
    switch(mode){
    case TITLE:
        scene(0,(anim>>1)%120);memset(screen+896,0,128);
        text(1,7,(timer/120)&1?T("< FILMS    UP BEST    MUSIC >"):T("A  HIT THE TRAIL      B  HELP"));
        break;
    case GUIDE:
        text(1,0,T("FIELD GUIDE"));num(26,0,row+1);text(28,0,T("/5"));invert(0);
        text(1,1,item(GUIDES,row));text(1,7,T("< > TURN PAGE         B BACK"));break;
    case ARCHIVE:case JUKEBOX:{
        bool films=mode==ARCHIVE;
        scene(films?row:7,films?36:(anim>>1)%90);
        memset(screen,0,128);memset(screen+768,0,256);
        text(1,0,films?T("PICTURE SHOW"):T("SONGBOOK"));num(25,0,row+1);
        text(27,0,films?T("/16"):T("/20"));invert(0);
        text(1,6,item(films?FILMNAMES:SCORENAMES,row));
        text(1,7,films?T("< > PICK    A PLAY    B BACK"):T("< > PLAY    A MUTE    B BACK"));break;
    }
    case RESUME:
        banner(T("THE WAGON BOOK"));
        text(2,2,item(PLACES,site));num(23,2,j.miles);text(25,2,T("MI"));
        button(4,T("RESUME TRIP"),0);button(5,T("NEW PARTY"),1);break;
    case BOOK:
        for(int i=0;i<5;i++){
            num(1,i,i+1);print(4,i,j.names[i]);
        }
        text(1,5,T("JOB"));text(8,5,item(JOBS,j.job));glyph(21,5,'$');num(26,5,stake());
        text(1,6,T("LEAVE"));text(8,6,item(MONTHS,j.month));text(12,6,T("1848"));
        text(1,7,T("OUTFIT WAGON               A"));
        wagon(62,8,anim>>2);invert(row);break;
    case NAME:
        banner(T("TRAVELER / UP DOWN TO EDIT"));print(12,3,j.names[edit]);
        invert(3,(12+letter)*4-1,5);text(2,6,T("< > POSITION       A DONE"));break;
    case SHOP:{
        text(1,0,T("OUTFITTERS              $"));num(30,0,j.dollars);invert(0);
        for(int i=0;i<8;i++){
            int x=i<4?1:17,y=1+i%4;
            text(x,y,item(ITEMS,i));num(x+12,y,j.stock[i]);
            if(row==i)invert(y,i<4?0:64,64);
        }
        if(row<8){
            text(1,5,T("LOT      COST $       B TIPS"));num(7,5,unit(row));num(18,5,price(row));
            text(1,6,T("< UNDO     BUY >     A BUY"));
        }else text(1,5,T("UP / DOWN TO CHANGE SUPPLIES"));
        button(7,site?T("RETURN TO CAMP            A"):T("HIT THE TRAIL             A"),8);
        break;
    }
    case ADVICE:banner(item(ITEMS,row));text(1,2,item(TIPS,row));
        text(1,6,T("< > BUY / UNDO       B BACK"));break;
    case CAMP:
        text(1,0,T("CAMP"));text(7,0,item(PLACES,site));num(30,0,j.miles);invert(0);
        for(uint8_t i=0;i<14;i++){
            int x=i<7?1:17,y=i%7+1;
            uint16_t p=i==4?item(PACES,j.pace):i==5?item(DIETS,j.diet):i==9&&atPost()?T("STORE"):item(CAMPS,i);
            text(x,y,p);
            if(i==4||i==5)glyph(x+12,y,'>');
            if(i==row)invert(y,i<7?0:64,64);
        }
        break;
    case PARTY:
        text(1,0,T("PARTY    HP    A TREAT   RX"));num(30,0,j.stock[MEDS]);invert(0);
        for(int i=0;i<5;i++){
            print(1,i+1,j.names[i]);num(11,i+1,j.health[i]);
            text(14,i+1,item(SICK,j.health[i]?j.sick[i]:j.dead[i]));
            if(!j.health[i])text(26,i+1,T("DEAD"));
        }
        invert(row+1);
        text(1,6,T("OX     LB      SHOT       $"));num(5,6,j.stock[OX]);num(13,6,j.stock[FOOD]);num(23,6,j.stock[SHOTS]);num(30,6,j.dollars);
        text(1,7,T("COATS    WHEEL   AXLE   POLE"));num(7,7,j.stock[COATS]);
        for(int i=0;i<3;i++)num(16+i*7,7,j.stock[WHEEL+i]);break;
    case DRIVE:case SCOUT:case SIGN:road();break;
    case HUNT:case RAFT:case FERRY:case FISH:action();break;
    case MAP:
        fetch(CHARTS+row*768UL,screen+128,768);
        text(1,0,item(PLACES,row));if(j.visited&(1UL<<row))text(23,0,T("VISITED"));
        text(1,7,T("UP SCOUT  DN HISTORY  A READ"));break;
    case HISTORY:
        banner(item(PLACES,row));text(1,1,item(LEAVES,row));text(1,7,T("< > TRAIL NOTES       B BACK"));break;
    case TALK:
        fetch(LETTERS+latest()*512UL,screen,512);
        text(2,4,chapter(latest()));text(1,7,T("A JOURNAL              B BACK"));invert(7);break;
    case STORY:{
        uint16_t p=chapter(location);int choice=remembered(location);
        banner(p+96);
        if(choice){
            text(2,2,p+310+(choice-1)*96);text(1,7,T("A CLOSE"));
        }else{
            text(2,1,p+126);button(6,p+250,0);button(7,p+280,1);
        }
        break;
    }
    case DIARY:
        for(int i=0;i<8;i++){
            int e=j.bookEvent[i]-1;if(e<0)continue;
            num(4,i,j.bookMiles[i]);text(6,i,T("MI"));text(10,i,e>=32?item(PLACES,e-32):item(EVENTS,e));
        }
        break;
    case TRADE:
        banner(T("AT THE WAGON CIRCLE"));
        text(2,2,T("GIVE"));num(12,2,lots[want]);text(15,2,item(ITEMS,want));
        text(2,3,T("TAKE"));num(12,3,lots[offer]);text(15,3,item(ITEMS,offer));
        text(2,6,T("UP WAIT ONE DAY"));text(2,7,T("A TRADE / 1 DAY      B BACK"));break;
    case REST:
        banner(T("UNDER THE STARS"));text(2,3,T("REST FOR       DAYS"));num(14,3,rest);
        text(2,5,T("FOOD NEEDED        LB"));num(19,5,rest*alive()*(3-j.diet));
        text(2,7,T("< > DAYS    A REST   B BACK"));break;
    case FORK:{
        banner(item(PLACES,site));int k=site==PASS?0:site==BLUES?2:4;
        text(1,2,T("WHICH WAY?"));button(4,item(FORKS,k),0);button(5,item(FORKS,k+1),1);
        glyph(1,7,'$');num(6,7,j.dollars);text(20,7,T("B CAMP"));break;
    }
    case CROSS:
        banner(item(PLACES,site));text(1,1,T("DEPTH      FT        RISK"));
        num(7,1,j.depth/2);glyph(8,1,'.');glyph(9,1,j.depth%2?'5':'0');
        for(int i=0;i<4;i++){
            int y=i+3;
            text(2,y,i==2&&site==SNAKE?T("GUIDE    COATS"):item(FERRYOPT,i));
            if(i==2&&site==SNAKE)num(9,y,guideFee());
            if(i==2&&site==BLUE_FORD)text(21,y,T("CLOSED"));
            else if(i<3){num(24,y,hazard(i));glyph(25,y,'%');}
            if(i==row)invert(y);
        }
        break;
    case INCIDENT:
        banner(item(EVENTS,note));
        fetch(INCIDENTS+(note*96u+((timer>>1)%96))*512UL,screen+256,512);
        if(note==ILL){print(2,1,j.names[victim]);text(11,1,item(SICK,cause));}
        else if(note==BROKEN){text(2,1,item(ITEMS,part));num(16,1,j.stock[part]);text(18,1,T("SPARE"));}
        else if(note==GRAVE){print(2,1,j.keepsake.lost);text(11,1,item(GRAVES,j.keepsake.ash));}
        else {text(2,1,item(PLACES,site));num(26,1,j.miles);text(28,1,T("MI"));}
        text(2,6,item(OPTIONS,note));break;
    case ANSWER:
        banner(T("TRAIL JOURNAL"));text(2,2,message);
        if(message==T("DIED ON THE TRAIL")){print(2,4,j.names[victim]);text(11,4,item(SICK,cause));}
        if(message==T("HUNT FINISHED")||message==T("FISHING FINISHED")){
            num(5,4,message==T("HUNT FINISHED")?meat:catchLB);text(7,4,T("LB / ONE DAY"));
        }
        text(2,7,T("A CONTINUE"));break;
    case EPITAPH:
        banner(T("WHAT SHALL THE STONE SAY?"));
        for(int i=0;i<4;i++)button(2+i,item(GRAVES,i),i);
        break;
    case ENDING:
        banner(alive()?T("OREGON CITY"):T("THE TRAIL ENDS"));
        if(breakdown){
            text(2,2,T("OXEN       CASH      FOOD"));num(9,2,j.stock[0]);num(19,2,j.dollars);num(30,2,j.stock[1]);
            text(2,4,item(JOBS,j.job));glyph(13,4,'X');num(15,4,j.job+1);
        }else{
            text(2,2,T("DAYS          MILES"));num(10,2,j.elapsed);num(26,2,j.miles);
            text(2,3,T("SURVIVORS     SCORE"));num(10,3,alive());num(26,3,score());
            if(row)text(2,4,row==1?T("MADE THE DOCK"):T("MISSED THE DOCK"));
        }
        if(alive())text(2,6,T("UP EPILOGUE    < > LEDGER"));
        text(2,7,T("A CLOSE THE BOOK"));break;
    case RECORDS:
        if(breakdown){
            banner(T("TRAIL STAMPS       < > SCORES"));
            for(int i=0;i<12;i++){
                int x=i<6?1:17,y=1+i%6;
                glyph(x,y,j.stamps&(1u<<i)?'+':'-');
                text(x+2,y,item(STAMPS,i));
            }
            text(1,7,T("+ EARNED ON A WINNING JOURNEY"));
            break;
        }
        banner(T("TEN BEST            < > STAMPS"));
        for(int i=0;i<10;i++){
            int x=i<5?1:17,y=i%5+2;
            num(x+1,y,i+1);Entry &e=j.keepsake.hall[i];
            for(int n=0;n<3;n++)glyph(x+3+n,y,e.initials[n]);
            num(x+12,y,e.score);
        }
        break;
    default:break;
    }
    if(noticeTicks){
        memset(screen+896,0,128);text(1,7,notice);invert(7);
    }
}
