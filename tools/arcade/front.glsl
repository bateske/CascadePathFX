// THE OUTSIDE. Main street at night: the wall of the saloon, its two doors, the
// title on ropes and the board one presses to go in.
//
// The wall and the doors are models under lamps. The title, the rope and the start
// board are cut-outs laid over each other, each with the shadow it throws.
//@ picture front size=1920,1080 arg=0 clear=1 ss=3 ink=1.8 quality=88
//@ picture front-tall size=1080,1920 arg=1 clear=1 ss=3 ink=1.8 quality=88
//@ picture door-left size=720,1000 arg=2 clear=1 ss=3 ink=2.4
//@ picture door-right size=720,1000 arg=3 clear=1 ss=3 ink=2.4
//@ picture sign size=1500,700 arg=4 clear=1 ss=3 ink=2.6
//@ picture rope size=48,240 arg=5 clear=1 ss=4 ink=2.6
//@ picture plank size=900,420 cells=1,2 arg=6 clear=1 ss=3 ink=2.6
//@ sign 0 size=2040,311 margin=0 text=CASCADE
//@ sign 1 size=900,243 margin=0 text=PATH
//@ sign 2 size=430,240 margin=0 text=FX
//@ sign 3 size=900,143 margin=0 text=WANTED
//@ sign 4 size=900,132 margin=0 text=ONE_AXLE
//@ sign 5 size=400,205 margin=0 text=$10
//@ sign 6 size=900,136 margin=0 text=BANKERS
//@ sign 7 size=600,106 margin=0 text=USE_THE
//@ sign 8 size=900,122 margin=0 text=SIDE_DOOR
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
const int WALL=1,POST=2,WALK=3,METAL=4,GLASS=5,SHEET=6,BOARD=7,NAIL=8,STAVE=9,HOOP=10,WHEEL=11,SHOE=12,LEAF=13,SLAT=14,SPRING=15,STEM=16,PETAL=17,EYE=18;
#define LOOP(i,n) for(int i=min(0,CELL);i<n;i++)       // keeps the compiler from unrolling the scene

// ---- shared ------------------------------------------------------------
vec3 facing(vec3 p,float e){
    int m=M;vec3 q=Q,n=vec3(0);
    LOOP(i,4){vec3 k=.5773*(2.*vec3(((i+3)>>1)&1,(i>>1)&1,i&1)-1.);n+=k*map(p+k*e);}
    M=m;Q=q;return normalize(n);
}
bool GHOST=false;                                       // on while light is traced: lanterns do not shade themselves
float block(vec3 p,vec3 l,float far){
    int m=M;vec3 q=Q;float t=.004,hit=0.;GHOST=true;
    LOOP(i,150){float d=map(p+l*t);if(d<.0004){hit=1.;break;}t+=clamp(d*.8,.001,.25);if(t>far)break;}
    M=m;Q=q;GHOST=false;return hit;
}
// Distance to a word, `wide` across, middle at c. Any unit, y up.
float word(int i,vec2 p,vec2 c,float wide){
    float h=wide*2.*PLATE[i].w/PLATE[i].z;return carve(i,vec2((p.x-c.x)/wide+.5,(c.y-p.y)/h+.5))*h;
}
float seg(vec2 p,float ax,float ay,float bx,float by,float ra,float rb){return sdLimb(p,vec2(ax,ay),vec2(bx,by),ra,rb);}

// ---- the street --------------------------------------------------------
float TOP,LS;vec3 LA,LB;                            // height of the doorway, size and places of the lanterns
bool TALL;float TURN;                                  // TURN: how a lantern hangs on its hook
void set(){
    TALL=ARG==1;TOP=TALL?4.549:2.2244;LS=TALL?1.35:1.12;
    LA=TALL?vec3(-.985,2.84,-.29):vec3(-1.49,1.74,-.25);LB=TALL?vec3(.985,2.84,-.29):vec3(1.335,1.74,-.25);
}
void lantern(vec3 p){
    if(GHOST)return;p/=LS;float far=sdBox(p-vec3(0,.08,.1),vec3(.16,.25,.22));if(far>.1){put(far*LS,METAL,p);return;}
    vec3 q=p;q.xz=rot(TURN)*q.xz;float w=mix(.050,.070,sat((q.y+.09)/.19));vec3 a=abs(q);
    put(sdBox(q-vec3(0,.005,0),vec3(w-.004,.09,w-.004))*.9*LS,GLASS,p);
    float d=sdBox(vec3(a.x-w,q.y-.005,a.z-w),vec3(.006,.095,.006))-.002;
    d=min(d,sdBox(q-vec3(0,-.102,0),vec3(.066,.012,.066))-.003);
    d=min(d,sdBox(q-vec3(0,-.128,0),vec3(.040,.014,.040))-.003);d=min(d,length(p-vec3(0,-.153,0))-.014);
    float r=mix(.098,.026,sat((q.y-.098)/.08));d=min(d,(sdBox(q-vec3(0,.138,0),vec3(r,.040,r))-.003)*.75);
    d=min(d,sdCyl(p-vec3(0,.196,0),.026,.02)-.002);d=min(d,sdCyl(p-vec3(0,.222,0),.042,.005)-.003);
    d=min(d,length(vec2(length(p.xy-vec2(0,.258))-.03,p.z))-.006);
    put(d*LS*.9,METAL,p);
}
void bracket(vec3 p){
    if(GHOST)return;p/=LS;float far=sdBox(p-vec3(.08,.27,.12),vec3(.14,.14,.17));if(far>.1){put(far*LS,HOOP,p);return;}
    float W=TALL?.156:.190,d=sdBez(p,vec3(.17,.16,W-.004),vec3(.15,.42,.04),vec3(0,.288,0),.011,.008);
    d=min(d,sdBez(p,vec3(.17,.27,W-.004),vec3(.06,.27,.17),vec3(.075,.345,.08),.008,.006));
    d=min(d,sdBox(p-vec3(.17,.215,W),vec3(.022,.085,.008))-.003);
    put(d*LS*(TALL?.55:.9),HOOP,p);
}
float siding(vec3 p,out vec3 q){
    const float h=.137;float k=floor(p.y/h),f=fract(p.y/h),off=hash(k*3.1)*2.3,j=floor((p.x+off)/2.3),id=k*7.+j;
    q=vec3(p.x,f*h,id);
    float z=-.007-.022*(1.-f)-.006*hash(id)-.003*sin(p.x*2.+id);
    return (z-p.z)*.7;
}
void barrelAt(vec3 p){
    float far=sdBox(p-vec3(0,.38,0),vec3(.27,.41,.27));if(far>.08){put(far,STAVE,p);return;}
    float a=atan(p.x,-p.z),y=(p.y-.38)/.38,r=.255-.052*y*y,l=length(p.xz);
    float s=TAU/20.,k=floor(a/s),e=abs(fract(a/s)-.5)*s*r;
    float d=max(l-r+.003*smoothstep(.030,.040,e),abs(p.y-.38)-.38);d=max(d,-max(l-r+.022,.735-p.y));
    put(d*.8,STAVE,vec3(a,p.y,k));
    float b=min(min(abs(p.y-.07),abs(p.y-.21)),min(abs(p.y-.55),abs(p.y-.69)))-.014;
    put((max(max(l-r-.006,r-l-.01),b)-.001)*.8,HOOP,p);
}
void wheelAt(vec3 p,float R){                            // flat on z=0, hub at the origin
    float l=length(p.xy),far=max(l-R,abs(p.z)-.09);if(far>.08){put(far,WHEEL,p);return;}
    put(sdBox(vec2(l-R+.034,p.z),vec2(.024,.020))-.004,WHEEL,vec3(atan(p.y,p.x)*R,l,1));
    put(sdBox(vec2(l-R+.004,p.z),vec2(.004,.022))-.002,HOOP,p);
    float a=atan(p.y,p.x),s=TAU/12.,k=floor(a/s);vec2 u=rot((k+.5)*s)*p.xy;
    if(k!=1.||l<.24-.05*sin(u.y*300.))put(max(length(vec2(u.y,p.z))-mix(.021,.014,sat(l/R)),l-R+.03)*.8,WHEEL,vec3(u,2.+k));
    put(sdCyl(p.xzy,.062,.055)-.006,WHEEL,vec3(p.xy,40));put(sdCyl(p.xzy-vec3(0,-.058,0),.068,.010)-.002,HOOP,p);
    put(sdCyl(p.xzy-vec3(0,-.07,0),.026,.02),STAVE,vec3(0,0,3));
}
void wildflower(vec3 p){                                 // Ida's. It came up between two boards
    float far=sdBox(p-vec3(-.01,.15,0),vec3(.10,.18,.07));if(far>.06){put(far*.86,STEM,p);return;}
    float d=sdBez(p,vec3(.02,-.01,0),vec3(.035,.12,.01),vec3(-.022,.225,-.02),.0055,.0042);
    vec3 q=p-vec3(.024,.055,0);q.xy=rot(-.62)*q.xy;d=min(d,sdEll(q-vec3(.036,0,0),vec3(.040,.011,.004)));
    q=p-vec3(.026,.085,0);q.xy=rot(.55)*q.xy;d=min(d,sdEll(q+vec3(.032,0,0),vec3(.034,.010,.004)));put(d*.6,STEM,p);
    q=p-vec3(-.026,.245,-.03);q.yz=rot(.25)*q.yz;float a=atan(q.y,q.x)+.3,s=TAU/6.,k=floor(a/s);vec2 u=rot((k+.5)*s-.3)*q.xy;
    put(sdEll(vec3(u.x-.036,u.y,q.z+.010*sin(u.x*30.)),vec3(.027,.0165,.0055))*.5,PETAL,vec3(k,u));put((length(q*vec3(1,1,1.3))-.0165)*.8,EYE,q);
}
const vec2 BILL=vec2(-1.425,1.06),NOTICE=vec2(1.448,1.10);
void street(vec3 p){
    vec3 q;float d=siding(p,q);float hole=sdBox(p.xy-vec2(0,TOP*.5-1.),vec2(1.08,TOP*.5+1.06));
    put(max(d,-hole),WALL,q);
    vec3 s=vec3(abs(p.x),p.yz);float side=sign(p.x);
    // posts and lintel, squared with an adze
    float dent=.004*noise(vec2(p.y*7.,side*3.+p.x*4.));
    put(sdBox(s-vec3(1.085,TOP*.5-.5,.01),vec3(.079,TOP*.5+.5,.085)-.012)-.012+dent,POST,vec3(p.y,p.x,side));
    if(p.y>TOP-.3){float g=.004*noise(vec2(p.x*7.,p.y*5.));
        put(sdBox(p-vec3(0,TOP+.19,-.02),vec3(1.36,.19,.105)-.014)-.014+g,POST,vec3(p.x,p.y,5));}
    // the boardwalk, planks laid towards the street
    float k=floor(p.x/.165),f=abs(fract(p.x/.165)-.5)*.165;
    put(max(p.y+.006*hash(k)+.012*step(.0795,f),p.z-.02),WALK,vec3(p.z,p.x,k));
    put(sdBox(p-vec3(0,.004,.0),vec3(.995,.012,.05))-.004,POST,vec3(p.x,p.z,9));
    TURN=.30;lantern(p-LA);TURN=-.30;lantern(p-LB);vec3 m=p-LA,o=p-LB;if(TALL){m.x*=-1.7;o.x*=1.7;}bracket(m);bracket(o);
    wildflower((p-vec3(TALL?1.02:1.13,0,-.30))/.86);
    // WANTED, on paper that has begun to curl
    float u=TALL?.60:1.;vec3 b=(p-vec3(TALL?vec2(-1.325,2.02):BILL,-.045))/u;b.xy=rot(-.035)*b.xy;b.z+=.05*pow(sat(-b.y/.29),2.)+.012*sin(b.x*9.);
    float cut=max(sdBox(b.xy,vec2(.205,.285))-.002+.003*noise(b.xy*40.),dot(b.xy-vec2(.205,-.285),normalize(vec2(1,-1)))+.055);
    put(max(cut,abs(b.z)-.0015)*.8*u,SHEET,b);
    vec2 n=vec2(abs(b.x)-.185,b.y-.262);put((length(vec3(n,b.z+.006))-.008)*u,NAIL,b);
    // BANKERS, painted on a board
    b=(p-vec3(TALL?vec2(1.325,2.02):NOTICE,-.042))/u;b.xy=rot(.02)*b.xy;put(board(b,vec3(.222,.205,.014),7.)*u,BOARD,b);
    put((length(vec3(abs(b.xy)-vec2(.198,.178),b.z+.018))-.009)*u,NAIL,b);
    // a wheel in want of an axle, and the rain barrel
    if(!TALL){b=p-vec3(-1.98,.485,-.17);b.yz=rot(.24)*b.yz;wheelAt(b,.47);}
    barrelAt(p-vec3(TALL?1.40:2.0,0,TALL?-.36:-.40));
    // a shoe for luck: on the post, or over the door where that is what one sees
    b=p-(TALL?vec3(0,TOP+.20,-.150):vec3(-1.070,1.60,-.105));b.xy=rot(.06)*b.xy/(TALL?1.5:1.);
    d=abs(length(b.xy*vec2(1.10,1.))-.050)-.0125;d=max(d,-max(abs(b.x)-.024,-b.y));
    put(max(d,abs(b.z)-.007)*.8,SHOE,vec3(atan(b.x,-b.y),length(b.xy),b.z));
}
// The poster, u in metres from its middle. 1 is ink.
float poster(vec2 u){
    float d=min(word(3,u,vec2(0,.212),.345),word(4,u,vec2(0,-.128),.30));d=min(d,word(5,u,vec2(0,-.212),.155));
    float f=sdBox(u,vec2(.187,.267));d=min(d,min(abs(f)-.0035,abs(f+.011)-.0012));
    d=min(d,sdBox(u-vec2(0,.166),vec2(.165,.0022)));d=min(d,sdBox(u-vec2(0,-.092),vec2(.165,.0022)));
    // its likeness: two wheels seen on edge and the timber between them, cracked through
    vec2 v=u-vec2(0,.038),w=vec2(abs(v.x)-.118,v.y)/vec2(.40,1.);
    float l=length(w),a=atan(w.y,w.x),k=TAU/8.;vec2 o=rot((floor(a/k)+.5)*k)*w;
    d=min(d,(abs(l-.092)-.0085)*.5);d=min(d,max(abs(o.y)-.0042,l-.09)*.5);d=min(d,(l-.024)*.5);
    w.x=abs(v.x);d=min(d,sdBox(vec2(w.x-.158,v.y),vec2(.008,.006))-.002);
    float beam=max(abs(v.y)-mix(.023,.014,sat(w.x/.12)),w.x-.112);
    float crack=abs(v.x-.010-.016*(abs(fract(v.y*38.+.2)-.5)*2.-.5)-v.y*.4)-.0042;
    d=min(d,max(beam,-crack));
    return step(d,0.);
}
float hand(vec2 u){                                      // points right, .1 long
    float d=sdBox(u-vec2(-.018,-.002),vec2(.020,.022))-.008;d=min(d,seg(u,0.,.014,.056,.014,.0088,.0075));
    d=min(d,seg(u,-.020,.022,.012,.036,.009,.007));
    for(int i=0;i<3;i++)d=min(d,seg(u,.0,-.002-.0125*float(i),.017-.003*float(i),-.002-.0125*float(i),.0062,.0062));
    return min(d,sdBox(u-vec2(-.062,-.002),vec2(.010,.030))-.002);
}
float notice(vec2 u){
    float d=min(word(6,u,vec2(0,.125),.385),word(7,u,vec2(0,.042),.235));
    d=min(d,word(8,u,vec2(0,-.045),.385));d=min(d,hand((u-vec2(.022,-.135))/1.25)*1.25);
    return d;
}
// The moon stands behind whoever is looking, so his shadow is on the wall already.
float visitor(vec2 v,float z){
    if(z<-.06)return v.y<.03?abs(v.x)-.20:1.;
    v.x*=.94;float d=smax(sdBox(v,vec2(.205,.235))-.03,.62*abs(v.x)+v.y-.325,.05);
    d=smin(d,length((v-vec2(0,.375))*vec2(1.12,.86))-.080,.07);d=min(d,length(vec2(max(abs(v.x)-.155,0.),v.y-.430-.9*v.x*v.x))-.013);
    return min(d,max(abs(v.x)-mix(.094,.072,sat((v.y-.43)/.12)),max(.43-v.y,v.y-.565+.013*exp(-v.x*v.x*2600.))));
}
const int AMBER[5]=int[5](0x2a1206,0x6b330c,0xb8661a,0xeda33c,0xffe39a);   // lamplight, as the room has it
const vec3 MOONWARD=normalize(vec3(-.55,.66,-.62));
const vec3 INSIDE=vec3(.15,2.0,2.5);
vec4 paintStreet(vec2 at){
    set();vec2 uv=screen(at);float foc=TALL?3.4:2.2;
    vec3 ro=vec3(0,TALL?1.4:1.125,-5.),rd=view(uv,foc,vec2(0,TALL?.6124:0.));
    float t=walk(ro,rd,3.6,(.14+5.)/rd.z);if(t<0.)return vec4(0);
    vec3 p=ro+rd*t;int m=M;vec3 q=Q,n=facing(p,.0009),pp=p+n*.003;
    float px=2.*t/(SIZE.x*FOC),b=noise(p.xy*vec2(9.,55.)+p.z*7.);
    // two lamps. A lamp's pool has a clean rim; past it there is only the moon.
    if(m==WALL)pp.z-=.014;                              // the laps have painted shadows
    float warm=0.,pool=0.,own=m==WALL?.10*(hash(q.z+4.)-.5):0.;
    LOOP(i,2){
        vec3 LL=(i==0?LA:LB)+vec3(0,0,-.03),l=LL-p;float d=length(l);l/=d;float reach=1.36-1.12*length((p-LL)*vec3(1.,1.02,1.))/(TALL?1.5:1.)+own;if(p.y>TOP)reach=max(reach,.80-.16*abs(p.x));
        if(reach<.06||m==STAVE&&p.x>1.3||m==HOOP&&p.x>1.72)continue;pool=max(pool,reach);
        warm+=reach*pow(sat(dot(n,l)+.02),.4)*(1.-block(pp,l,d-.02));
    }
    float moon=0.;bool porch=false;
    {vec3 h=p+MOONWARD*((-1.5-p.z)/MOONWARD.z);float eave=(TALL?4.05:2.86)+.07*abs(sin(h.x*9.));   // the porch roof and its trim
     vec2 v=vec2(p.x-1.42-.75*min(0.,p.z+.03),p.y);
     if(h.y<eave&&(TALL||visitor(v,p.z)>0.))moon=(.10+.9*sat(dot(n,MOONWARD)))*(1.-block(pp,MOONWARD,2.5));else{moon=.02;porch=h.y>=eave;}}
    // what falls out of the door
    float door=0.;{vec3 l=INSIDE-p;float z=p.z/(p.z-INSIDE.z);vec3 c=mix(p,INSIDE,z);
     if(p.z<.0&&abs(c.x)<1.&&c.y<TOP)door=sat(dot(n,normalize(l))+.45);if(p.z>=-.005&&abs(n.x)>.5&&abs(p.x)<1.02||n.y<-.6&&p.y>TOP-.1&&abs(p.x)<1.1&&m==POST)door=.9;}
    float id=float(m);vec3 c;float g=0.;
    if(m==WALL){g=grain(q.xy,q.z,px);id+=q.z*.037;}
    if(m==POST){g=grain(q.xy,q.z+20.,px);id+=q.z*.05;}
    if(m==WALK){g=grain(q.xy,q.z,px);id+=q.z*.031;}
    if(m==STAVE)id+=q.z*.03;
    if(m==WHEEL||m==PETAL)id+=q.z*.03;
    bool lampside=pool>.11+.05*(b-.5);float L=max(warm*(lampside?1.:0.),door*.95);bool hot=lampside||porch||door>.1;
    int kw=tone(L,b,.045),km=tone(moon*(m==WALL?.42:m==WALK?.44:m==STAVE?.58:m==HOOP?.90:.66),b,.03),kg=int(g);if(hot?kw<2:km<2)kg=0;
    #define DUSK(ink) (hot?under(ink,kw-kg):under(MOON,km-kg))
    if(m==WALL){if(q.y>.1265){kw=0;km=0;kg=0;}c=DUSK(OAK);vec2 v=vec2(abs(fract(p.x/.52+.13)-.5)*.52,q.y-.021);if(length(v)<.0068)c=hex(NIGHT[0]);else if(length(v)<.0105&&v.y>.002&&(hot?kw>1:km>0))c=hot?under(OAK,min(kw+1,4)):under(MOON,km+1);}
    if(m==POST){c=DUSK(OAK);if(door>.8)c=under(PINE,3-kg);if(q.z==9.)c=n.y>.5?hex(PINE[3]):hex(OAK[2]);
        if(!TALL&&q.z==1.&&n.z<-.8&&hot){vec2 v=p.xy-vec2(1.045,1.16);float row=floor(v.y/.075);v.y-=(row+.5)*.075;v.x+=.004*sin(row*5.+v.y*60.);
            float k=clamp(round(v.x/.0175),0.,3.),e=max(abs(v.x-k*.0175)-.0022,abs(v.y-.003*sin(k*4.+row))-.024);if(row<0.&&row>-4.){if(row>-3.)e=min(e,sdSeg(v,vec2(-.012,-.016),vec2(.064,.016))-.0022);else if(k>1.)e=1.;if(e<0.)c=under(PINE,3);}}}
    if(m==STEM)c=under(GREEN,n.y*.7-n.x*.6>.1?3:2);
    if(m==PETAL)c=under(PAPER,n.x*.6-n.y*.8+.35*n.z<-.1?4:3);
    if(m==EYE)c=under(BRASS,n.x-n.y<0.?4:3);
    if(m==WALK)c=door>.1?under(OAK,3+int(p.z>-.28)-kg):DUSK(OAK);
    if(m==STAVE)c=DUSK(OAK);
    if(m==WHEEL)c=DUSK(BARN);
    if(m==HOOP||m==NAIL)c=DUSK(IRON);
    if(m==SHOE){kw=min(kw+1,4);c=DUSK(IRON);if(hot&&abs(q.y-.052)<.0028&&abs(q.x)>.9)c=hex(IRON[0]);}
    if(m==METAL)c=cel(BRASS,.18+.75*sat(dot(n,normalize(vec3(-.6,.45,-.8)))));
    if(m==GLASS){vec3 l=p.x<0.?LA:LB;vec2 f=(ro+rd*(l.z-ro.z)/rd.z-l).xy/LS+vec2(0,.052);       // the flame, seen through the pane
        float w=.024*pow(sat(1.-f.y/.095),.75)*sqrt(sat(f.y/.022));c=f.y>0.&&abs(f.x-.006*sin(f.y*50.))<w?FLAME:FIRE;
        if(f.y<=0.&&abs(f.x)<.021&&f.y>-.012||f.y<=-.012&&abs(f.x)<.034)c=hex(BRASS[0]);}
    if(m==SHEET){c=hot?under(PAPER,clamp(kw+1,1,3)):under(MOON,km+1);if(q.z<.0&&poster(q.xy)>0.)c=hot?under(PAPER,0)*vec3(.42,.38,.36):hex(MOON[0]);}
    if(m==BOARD){kg=int(grain(q.xy,9.,px));kw=min(kw+1,3);c=DUSK(BARN);if(notice(q.xy)<0.)c=hot?under(PAPER,kw):under(MOON,3);}
    outline(id,t);return vec4(c,1);
}

// ---- the doors ---------------------------------------------------------
// One leaf, a metre wide, hinge at x=0, 1.389 high. The right one is its mirror.
float crown(float x){float s=sat((x-.10)/.80);return 1.372-.265*(.5-.5*cos(PI*s));}
float skirt(float x){float s=sat((x-.10)/.80);return .018+.165*(.5-.5*cos(PI*s));}
void leaf(vec3 p){
    if(ARG==3)p.x=1.-p.x;
    float x=p.x,y=p.y,hi=crown(x),lo=skirt(x);
    float edge=max(max((y-hi)*.72,(lo-y)*.80),max(.046-x,x-.988));
    // two openings, upper and lower, with the rail between them
    float in1=max(max((y-hi+.105)*.72,.735-y),max(.150-x,x-.890)),in2=max(max((lo+.110-y)*.80,y-.610),max(.150-x,x-.890));
    float open=min(in1,in2);
    float d=smax(max(edge,-open),abs(p.z)-.020,.008);
    // a raised bead round every opening
    put(d*.9,LEAF,vec3(x,y,edge));
    put((length(vec2(open-.013,p.z+.020))-.0065)*.7,LEAF,vec3(x,y,9));
    // slats
    if(max(edge,open-.03)<.02&&y>lo-.05){
        const float s=.0660;float k=floor(y/s);
        for(int i=0;i<=1;i++){float kk=k+float(i)-step(fract(y/s),.5);vec3 q=vec3(x-.52,y-(kk+.5)*s,p.z);q.yz=rot(.70)*q.yz;
            put(max(sdBox(q,vec3(.40,.0212+.0012*hash(kk),.0050))-.0015,open-.02)*.8,SLAT,vec3(x,q.y,kk));}
    }
    // spring hinges and their plates
    for(int i=0;i<2;i++){float h=i==0?1.16:.215;vec3 q=p-vec3(.027,h,-.004);
        put(sdCyl(q,.0185,.070)-.002+.0015*sin(q.y*330.),SPRING,q);
        put(sdCyl(vec3(q.x,abs(q.y)-.080,q.z),.0225,.009)-.002,SPRING,q);
        put(length(vec3(q.x,abs(q.y)-.096,q.z))-.012,SPRING,q);
        vec3 r=q-vec3(.080,0,-.018);float w=mix(.056,.024,sat((r.x+.052)/.104));put((sdBox(r,vec3(.052,w,.003))-.002)*.8,HOOP,q);
        put(length(vec3(r.x-.026,abs(r.y)-.012,r.z+.004))-.0075,NAIL,q);put(length(vec3(r.x+.022,abs(r.y)-.026,r.z+.004))-.0075,NAIL,q);
    }
}
vec4 paintDoor(vec2 at){
    vec2 uv=screen(at);float foc=12.;vec3 ro=vec3(.5,.6945,-6.),rd=view(uv,foc,vec2(0));
    float t=walk(ro,rd,5.8,6.1);
    if(t<0.){                                           // between the slats: the lamplight of the room
        vec2 g=ro.xy+rd.xy*6.;if(ARG==3)g.x=1.-g.x;
        if(g.x<.050&&abs(g.y-.69)<.66)return vec4(hex(NIGHT[0]),1);          // the slit along the post
        if(g.x<.150||g.x>.890||min(crown(g.x)-.105-g.y,g.y-skirt(g.x)-.110)<0.)return vec4(0);
        EDGE=-9.;return vec4(under(AMBER,length((g-vec2(.80,.80))*vec2(1.,.80))+.02*noise(g*vec2(9.,40.))<.60?3:2),1);
    }
    vec3 p=ro+rd*t;int m=M;vec3 q=Q,n=facing(p,.0006);
    bool rail=m==LEAF&&q.z<8.&&q.x>.150&&q.x<.890;float px=2.*t/(SIZE.x*FOC),b=noise((rail||m==SLAT?q.xy:q.yx)*vec2(4.,50.)),g;
    vec3 l=normalize(vec3(-.55,.62,-.62));float sh=block(p+n*.002,l,.6);
    float glow=1.02-.40*length((p.xy-vec2(ARG==3?-.15:.0,1.45))*vec2(1.,.72)),L=glow*(.18+1.05*sat(dot(n,l)))*(1.-.80*sh);
    vec3 c;float id=float(m);
    if(m==LEAF){
        g=rail?grain(q.xy,3.,px):grain(q.yx,q.x>.5?5.:6.,px);
        float hands=length((q.xy-vec2(.945,.70))*vec2(1.,.42))+.012*noise(q.xy*vec2(30.,9.));
        int k=tone(L,b,.07)-int(g);if(q.z<8.&&hands<.040&&sh<.5)k=4;else if(q.z<8.&&hands<.066&&sh<.5)k=max(k,3);
        c=under(OAK,k);id+=q.z>8.?.4:rail?.0:q.x>.5?.3:.6;
    }
    if(m==SLAT){g=grain(q.xy,q.z,px);int k=tone(L*.50,b,.05)-int(g);c=under(OAK,k);if(q.y>.0172)c=hex(AMBER[3]);if(n.y<-.3)c=hex(OAK[0]);id+=.1*q.z;}
    if(m==SPRING)c=cel(BRASS,.1+1.0*sat(dot(n,l)));
    if(m==HOOP)c=cel(BRASS,L*.95);
    if(m==NAIL)c=cel(BRASS,.2+.9*sat(dot(n,l)));
    outline(id,t);return vec4(c,1);
}
void scene(vec3 p){if(ARG<=1)street(p);else leaf(p);}

// ---- cut-outs. Pixels, y down ------------------------------------------
vec4 PIC;                                                // what has been laid down so far
void lay(float d,vec3 c,float id){if(d<0.){PIC=vec4(c,1);EDGE=id*10.;}}
// A rope of radius r down the line x=0. Repeats every 240 in y.
bool strand(vec2 p,float r,out vec3 c,out float id){
    float s=p.x<0.?-.46:.46,rr=r*(1.+.07*cos(TAU*(p.y/40.+s)));c=vec3(0);id=0.;if(abs(p.x)>rr)return false;
    float u=p.x/rr,a=p.y/40.+.92*asin(clamp(u,-1.,1.))/PI,f=fract(a);
    float L=.62-.42*u+.34*sin(TAU*(f-.10));int k=tone(L,.5,0.);if(fract(f*3.+.2)<.13&&abs(u)<.93)k--;
    c=under(ROPE,k);id=mod(floor(a),2.)*.5+1.;return true;
}
float ox(vec2 p,float g){                                // faces left, 100 long, feet on y=0
    float d=seg(p,34.,42.,84.,43.,17.,16.);d=smin(d,seg(p,30.,50.,46.,52.,9.,10.),6.);
    d=smin(d,seg(p,32.,46.,14.,46.,13.,8.5),5.);d=min(d,seg(p,14.,45.,2.,30.,8.,5.));
    d=min(d,seg(p,14.,52.,5.,60.,2.8,2.2));d=min(d,seg(p,5.,60.,4.,69.,2.2,1.));d=min(d,seg(p,17.,53.,22.,64.,2.6,1.2));
    d=min(d,seg(p,30.,32.,30.-g,14.,6.,4.));d=min(d,seg(p,30.-g,14.,28.-g*1.6,2.,4.,3.4));
    d=min(d,seg(p,38.,32.,40.+g,14.,6.,4.));d=min(d,seg(p,40.+g,14.,45.+g*1.4,2.,4.,3.4));
    d=min(d,seg(p,82.,36.,79.-g,16.,8.,4.));d=min(d,seg(p,79.-g,16.,80.-g*1.5,2.,4.,3.4));
    d=min(d,seg(p,90.,36.,94.+g,16.,7.,4.));d=min(d,seg(p,94.+g,16.,97.+g,2.,4.,3.4));
    return min(d,seg(p,99.,48.,103.,20.,2.2,2.8));
}
float walker(vec2 p,float h,int who){                    // h tall. 0 man, 1 woman, 2 boy, 3 girl with a flower
    p/=h/80.;float d=length(p-vec2(0,66))-7.5;
    if(who==0||who==2){
        d=min(d,seg(p,1.,52.,2.,32.,9.,7.5));d=min(d,seg(p,1.,32.,-9.,2.,6.,3.6));d=min(d,seg(p,3.,32.,13.,3.,6.,3.6));
        d=min(d,seg(p,-13.,70.,13.,71.,2.,2.));d=min(d,sdBox(p-vec2(0,75),vec2(6.5,4.5))-1.5);
        d=min(d,seg(p,-4.,53.,-14.,40.,4.,3.));if(who==0)d=min(d,seg(p,-15.,62.,-19.,1.,1.5,1.5));
    }else{
        d=min(d,seg(p,1.,52.,2.,42.,7.5,7.));d=min(d,max(max(abs(p.x-3.)-mix(18.,6.,sat(p.y/42.)),-p.y+1.),p.y-44.));
        d=min(d,length(p-vec2(2,69))-8.5);d=min(d,seg(p,-9.,71.,-4.,62.,1.8,1.8));
        if(who==3){d=min(d,seg(p,-4.,52.,-19.,60.,3.2,2.8));d=min(d,seg(p,-19.,50.,-22.,88.,1.6,1.6));
            for(int i=0;i<6;i++){float a=float(i)*TAU/6.;d=min(d,length(p-vec2(-22,93)-8.*vec2(cos(a),sin(a)))-4.6);}}
        else d=min(d,seg(p,-3.,52.,-12.,38.,3.5,3.));
    }
    return d*h/80.;
}
float cart(vec2 p,float x,float r){                      // a wheel standing at x
    p-=vec2(x,r);float l=length(p),d=abs(l-r+3.)-3.;float a=atan(p.y,p.x),s=TAU/8.;vec2 u=rot((floor(a/s)+.5)*s)*p;
    return min(min(d,max(abs(u.y)-1.5,l-r)),l-5.);
}
float hood(vec2 p){float u=(p.x-98.)/66.;return max(max(p.y-109.-9.*u*u,53.-p.y),abs(p.x-98.)-54.-12.*sat((p.y-53.)/60.));}
float tree(vec2 p,float h){                              // foot at the origin
    float d=max(abs(p.x)-h*.045,max(p.y-h*.2,-p.y));
    for(int i=0;i<3;i++){float a=h*(.14+.25*float(i)),w=h*(.30-.065*float(i)),k=h*(.42-.02*float(i));vec2 q=vec2(abs(p.x),p.y-a);d=min(d,max(-q.y,(q.y*w+q.x*k-w*k)/length(vec2(w,k))));}
    return d;
}
// Letters cut to a V: the side towards the lamp lies in shade, the far side catches it.
// g is the way out of the letter, felt for all round so that a facet stays one flat tone.
int chisel(vec2 g){return dot(g,vec2(-.6,-.8))>0.?1:3;}
float arcTop(float x){float u=(x-750.)/720.;return 20.+226.*u*u;}
float cascade(vec2 p){float y=arcTop(p.x)+44.;return carve(0,vec2((p.x-750.)/1290.+.5,(p.y-y)/232.))*220.;}
float path(vec2 p){float u=(p.x-750.)/215.,top=352.+62.*u*u;return carve(1,vec2((p.x-750.)/430.+.5,(p.y-top)/(492.-top)))*118.;}
float fx(vec2 p){return carve(2,vec2((p.x-1236.)/228.+.5,(p.y-476.)/132.))*130.;}
float slab(vec2 p){                                      // the outline of the board
    float x=abs(p.x-750.);float e=max(x-712.,max((arcTop(p.x)-p.y)*.88,p.y-640.));
    return smax(e,-(length(vec2(x-712.,p.y-428.))-26.),4.);
}
#define OUT(f,g) {g=vec2(0);for(int a=0;a<12;a++){vec2 o=vec2(cos(float(a)*TAU/12.),sin(float(a)*TAU/12.));g+=o*f(p+o*3.);}}
vec4 paintSign(vec2 p){
    PIC=vec4(0);EDGE=0.;vec3 c;float id,px=1.;
    // ropes, rings and eyes
    for(int i=0;i<2;i++){
        vec2 q=p-vec2(i==0?270.:1230.,0);if(abs(q.x)<24.&&q.y<34.&&strand(q,16.,c,id)){PIC=vec4(c,1);EDGE=id*10.;}
        vec2 r=q-vec2(0,62);float l=abs(length(r)-34.)-6.5;lay(l,under(IRON,dot(normalize(r),vec2(-.6,-.8))*sign(length(r)-34.)>.1?3:1),2.);
        vec2 k=vec2(q.x,q.y-31.);lay(sdBox(k,vec2(21.,13.))-5.,under(ROPE,2+int(k.x+k.y<-4.)-int(k.x+k.y>16.)),3.+floor((k.y+k.x*.3+40.)/11.)*.5);
        lay(sdBox(q-vec2(0,112),vec2(7.,26.))-3.,under(IRON,q.x<0.?3:1),4.);
    }
    float light=1.12-length((p-vec2(180.,60.))*vec2(.72,1.))/1050.,b=noise(p*vec2(.012,.09));
    float d=slab(p);
    // thickness first, then the face in four planks
    lay(slab(p-vec2(3,13)),hex(NIGHT[1]),5.);
    float seam=p.y<206.?0.:p.y<372.?1.:p.y<520.?2.:3.;
    if(d<0.){
        float g=grain(p/520.,3.+seam,1./520.);int k=tone(light*.52,b,.05)-int(g);PIC=vec4(under(GREEN,k),1);EDGE=(6.+seam*.1)*10.;
        float rim=abs(d+19.)-4.;if(rim<0.){PIC.rgb=under(BRASS,light>.62?3:2);EDGE=70.;}
    }
    if(d<-26.){
        #define GOLD(f,i) {float e=f(p);if(e<0.){vec2 n;OUT(f,n)int k=chisel(n)+int(light>.70);PIC=vec4(under(BRASS,k),1);EDGE=i*10.;}}
        GOLD(cascade,8.) GOLD(fx,8.5)
        for(int i=0;i<3;i++){vec2 q=vec2(p.x-(i==0?205.:i==1?282.:352.),628.-p.y);float e=tree(q,i==0?150.:i==1?192.:120.);if(e<0.){PIC=vec4(under(GREEN,q.x<0.?3:2),1);EDGE=(9.+float(i))*10.;}}
    }
    // the sun stands proud of the board
    vec2 o=p-vec2(750,644);float sun=max(length(o)-318.,o.y);
    vec2 os=o-vec2(16,20);if(d<0.&&max(length(os)-318.,o.y)<0.&&sun>0.){PIC.rgb*=.42;EDGE+=3.;}
    lay(max(length(o-vec2(4,7))-318.,o.y),hex(PAPER[1]),12.);
    if(sun<0.){
        float g=grain(p/520.+3.,8.,1./520.);int k=light>.52+.06*(b-.5)?3:2;PIC=vec4(under(PAPER,k-int(g)),1);EDGE=130.;
        if(sun>-9.)PIC.rgb=hex(PAPER[4]);
        if(path(p)<0.){vec2 n;OUT(path,n)int k=chisel(n);PIC.rgb=under(BARN,k>1?1:0);EDGE=140.;}
        vec2 q=vec2(p.x-728.,632.-p.y);vec2 w=q-vec2(8,0);
        float t=min(ox(q+vec2(212,0),5.),ox(q+vec2(104,0),-4.));t=min(t,walker(q+vec2(238,0),92.,0));
        t=min(t,walker(q-vec2(201,0),86.,1));t=min(t,walker(q-vec2(236,0),70.,1));t=min(t,walker(q-vec2(267,0),58.,2));t=min(t,walker(q-vec2(301,0),44.,3));
        t=min(t,seg(q,-110.,34.,40.,34.,1.6,1.6));
        t=min(t,min(cart(w,58.,22.),cart(w,136.,28.)));t=min(t,sdBox(w-vec2(97,45),vec2(62.,9.))-1.);
        float cv=hood(w);
        if(cv<0.){PIC.rgb=hex(PAPER[4]);float u=(w.x-98.)/62.,rib=abs(fract(u*2.+.5)-.5)*31.;if(rib<1.6||cv>-4.5)PIC.rgb=hex(NIGHT[0]);}
        if(t<0.)PIC.rgb=hex(NIGHT[0]);
    }
    // the ground they walk on
    vec2 h=p-vec2(750,662);float ends=6.*noise(vec2(p.y*.12,p.x>750.?3.:9.));
    float bar=sdBox(h,vec2(726.-ends,25.))-3.;
    if(PIC.a>0.&&sdBox(h-vec2(10,14),vec2(726.,25.))<0.&&bar>0.)PIC.rgb*=.45;
    lay(sdBox(h-vec2(3,8),vec2(726.-ends,25.))-3.,hex(NIGHT[1]),15.);
    if(bar<0.){float g=grain(p/520.,14.,1./520.);PIC=vec4(under(BARN,(p.y<645.?3:2)-int(light<.45)-int(g)),1);EDGE=160.;}
    for(int i=0;i<4;i++){vec2 q=vec2(abs(p.x-750.)-(i<2?690.:372.),p.y-(i%2==0?662.:662.));lay(length(q)-7.,under(IRON,q.x+q.y<0.?3:1),17.);}
    return PIC;
}
vec4 paintRope(vec2 p){
    vec3 c;float id;EDGE=0.;if(!strand(p-vec2(24,0),16.,c,id))return vec4(0);EDGE=id*10.;return vec4(c,1);
}
vec4 paintPlank(vec2 p){                                 // 900 x 210. Up, then pushed in
    PIC=vec4(0);EDGE=0.;float down=float(CELL);vec2 m=vec2(450,98)+down*vec2(5,9),h=vec2(412,68);
    vec2 q=p-m;float e=5.*noise(vec2(q.y*.10,q.x>0.?3.:8.))+13.*smoothstep(.52,.80,noise(vec2(q.y*.06+4.,q.x>0.?1.:5.)));
    float d=sdBox(q,h-vec2(e,0.))-6.+1.5*noise(q.x*.02);
    vec2 s=q-mix(vec2(16,24),vec2(6,8),down);float sh=sdBox(s,h-vec2(e,0.))-6.;
    if(sh<0.)PIC=vec4(18./255.,10./255.,6./255.,.55);
    lay(sdBox(q-vec2(2,mix(12.,5.,down)),h-vec2(e,0.))-6.,hex(PINE[0]),1.);
    if(d<0.){
        float g=grain(q/430.,2.,1./430.),b=noise(q*vec2(.010,.10));int k=(d>-7.&&(q.y<-60.||q.x<-400.))?4:q.x+q.y*.8>mix(300.,-240.,down)+30.*(b-.5)?2:3;if(abs(q.x)<350.-110.*noise(vec2(q.y*.16,q.x>0.?2.:7.))&&abs(q.y)<46.)g=0.;PIC=vec4(under(PINE,k-int(g)),1);EDGE=20.;
        float r=abs(sdBox(q,vec2(384,50))-4.)-1.6;if(r<0.)PIC.rgb=hex(PINE[0]);
    }
    vec2 n=vec2(abs(q.x)-366.,q.y);lay(length(n-vec2(3,4))-9.,hex(PINE[0]),2.);lay(length(n)-9.,under(IRON,n.y+sign(q.x)*n.x<0.?3:1),3.);
    return PIC;
}
vec4 paint(vec2 at){return ARG<=1?paintStreet(at):ARG<=3?paintDoor(at):ARG==4?paintSign(at):ARG==5?paintRope(at):paintPlank(at);}
