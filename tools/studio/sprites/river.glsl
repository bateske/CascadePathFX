// What floats on the Columbia, and what swims under Emmet's boat.
//@ sprite raft frames=12 size=72,40 anchor=34,37 edge=0 sharp=.7 crumb=3
//@ sprite rock frames=18 size=40,32 anchor=20,25 edge=1 sharp=.7 crumb=5
//@ sprite dock frames=6 size=56,48 anchor=26,44 edge=0 sharp=.7 crumb=3
//@ sprite trout-small frames=6 size=20,24 anchor=10,6 edge=0 sharp=.7 crumb=2
//@ sprite trout frames=6 size=32,40 anchor=16,9 edge=0 sharp=.7 crumb=2
//@ sprite trout-big frames=6 size=44,48 anchor=22,11 edge=0 sharp=.7 crumb=2
//@ sprite angler frames=4 size=40,24 anchor=36,17 edge=1 sharp=.7 crumb=2
//@ sprite splash frames=6 size=48,24 anchor=24,20 edge=0 sharp=.4 crumb=4
#include "core.glsl"
#include "march.glsl"
#include "people.glsl"
const float PITCHED=.86;                   // from the heart of one log to the next
const int LOGS=80,SAWN=81,OAR=85;
// ---- the raft ----------------------------------------------------------
// The river's own lens: 3 m up, 64 pixels of focal length, 5.65 m astern.
Body R;vec3 GRIP,LOCK,BLADE;vec4 RIDE;   // RIDE: heave, roll, pitch, yaw
int PART;                                // 0 the raft, 1 Jonah, 2 his sweep
vec3 aboard(vec3 p){
    p-=vec3(0,RIDE.x,5.65);
    p.xz=rot(RIDE.w)*p.xz;p.xy=rot(RIDE.y)*p.xy;
    p.z-=2.5;p.zy=rot(RIDE.z)*p.zy;p.z+=2.5;return p;
}
void boulder(vec3 p);
void scene(vec3 w){
    if(SHOT==1){boulder(w);return;}
    vec3 p=aboard(w);
    if(PART==1){person(p,R);return;}
    if(PART==2){
        put(sdLimb(p,GRIP,BLADE,.055,.07),OAR,p);
        vec3 o=normalize(BLADE-GRIP),e=p-BLADE;float s=dot(e,o);e-=o*s;
        put(max(length(e*vec3(1,1,.4))-.15,abs(s+.30)-.42)*.6,OAR,p);return;
    }
    // Five fat logs.
    float i=clamp(floor(p.x/PITCHED+.5),-2.,2.),x=p.x-i*PITCHED,h=hash(i+6.);
    float z0=-.05+.16*h,z1=5.-.35*hash(i+11.);
    vec2 v=vec2(length(vec2(x,p.y-.17))-.40,max(z0-p.z,p.z-z1));
    float d=min(max(v.x,v.y),0.)+length(max(v,0.));
    put(d,v.y>v.x-.02?SAWN:LOGS,vec3(x,p.y-.17,p.z));
    // Two poles lashed across.
    put(sdCap(p,vec3(-2.2,.62,.62),vec3(2.2,.64,.55),.085),OAR,p);
    put(sdCap(p,vec3(-2.1,.62,4.45),vec3(2.1,.62,4.5),.085),OAR,p);
}
// Marches, and leaves in `miss` how many pixels the ray cleared the thing by.
float graze(vec3 ro,vec3 rd,out float miss){
    float t=3.;miss=1e3;
    for(int i=0;i<90&&t<14.;i++){float d=map(ro+rd*t);miss=min(miss,d*64./t);if(d<t*4e-4){miss=0.;return t;}t+=d*.8;}
    return -1.;
}
// Their wagon, lashed down athwart the logs, so she shows us her whole flank: the long
// swayed cover on its three hoops, both ends leaning out, the box and two spoked wheels.
// Every spoke has to land on the panel, so she is inked by hand, a row to a line, the left
// twenty pixels in the first word and the right twenty in the second. # is moonlight.
const uvec2 COVER[17]=uvec2[17](
    uvec2(0x00000u,0x00000u), // ........................................
    uvec2(0x70000u,0x00006u), // .###.................................##.
    uvec2(0x7fa00u,0x00afeu), // .########.#.................#.#.#######.
    uvec2(0x3fbe2u,0x87bfcu), // ..#######.#####...#.#....####.########..
    uvec2(0x3fbfeu,0xffbfcu), // ..#######.#########.#########.########..
    uvec2(0x3fbfeu,0xffbfcu), // ..#######.#########.#########.########..
    uvec2(0x1fbfeu,0xffbf8u), // ...######.#########.#########.#######...
    uvec2(0x1fbfeu,0xffbf8u), // ...######.#########.#########.#######...
    uvec2(0x1fbfeu,0xffbf8u), // ...######.#########.#########.#######...
    uvec2(0x0fdfeu,0xff7f0u), // ....######.########.########.#######....
    uvec2(0x0fdfeu,0xff7f0u), // ....######.########.########.#######....
    uvec2(0x07dfeu,0xff7e0u), // .....#####.########.########.######.....
    uvec2(0x07dfeu,0xff7e0u), // .....#####.########.########.######.....
    uvec2(0x07dfeu,0xff7c0u), // .....#####.########.########.#####......
    uvec2(0x00000u,0x00000u), // ........................................
    uvec2(0x0ffffu,0xffff0u), // ....################################....
    uvec2(0x07fffu,0xfffe0u)); // .....##############################.....
const uint HIND[13]=uint[13](
    0x01f0u, // ....#####....
    0x064cu, // ..##..#..##..
    0x0842u, // .#....#....#.
    0x0842u, // .#....#....#.
    0x1c47u, // ###...#...###
    0x1359u, // #..##.#.##..#
    0x10e1u, // #....###....#
    0x1359u, // #..##.#.##..#
    0x1c47u, // ###...#...###
    0x0842u, // .#....#....#.
    0x0842u, // .#....#....#.
    0x064cu, // ..##..#..##..
    0x01f0u); // ....#####....
const uint FORE[11]=uint[11](
    0x00f8u, // ...#####...
    0x0326u, // .##..#..##.
    0x0222u, // .#...#...#.
    0x0623u, // ##...#...##
    0x05adu, // #.##.#.##.#
    0x0471u, // #...###...#
    0x05adu, // #.##.#.##.#
    0x0623u, // ##...#...##
    0x0222u, // .#...#...#.
    0x0326u, // .##..#..##.
    0x00f8u); // ...#####...
// Where a point aboard lands on the panel, in pixels from the anchor, y down.
vec2 berth(vec3 p){
    p.z-=2.5;p.zy=rot(-RIDE.z)*p.zy;p.z+=2.5;
    p.xy=rot(-RIDE.y)*p.xy;p.xz=rot(-RIDE.w)*p.xz;p+=vec3(0,RIDE.x,5.65);
    return vec2(64.*p.x/p.z,64.*(3.-p.y)/p.z-34.);
}
// The sawn ends of the logs, no two alike: pale wood with one dark ring round a heart
// that is never in the middle. Each is stamped on whole pixels.
const uint SAWNEND[27]=uint[27](
    0x07cu,  // ..#####..
    0x0feu,  // .#######.
    0x1c7u,  // ###...###
    0x1bbu,  // ##.###.##
    0x1bbu,  // ##.###.##
    0x1bbu,  // ##.###.##
    0x1c7u,  // ###...###
    0x0feu,  // .#######.
    0x07cu,  // ..#####..
    0x078u,  // ..####...
    0x0fcu,  // .######..
    0x1feu,  // ########.
    0x1c7u,  // ###...###
    0x1bbu,  // ##.###.##
    0x1b3u,  // ##.##..##
    0x1cfu,  // ###..####
    0x0feu,  // .#######.
    0x07cu,  // ..#####..
    0x07cu,  // ..#####..
    0x0f6u,  // .####.##.
    0x18fu,  // ##...####
    0x177u,  // #.###.###
    0x177u,  // #.###.###
    0x177u,  // #.###.###
    0x18fu,  // ##...####
    0x0feu,  // .#######.
    0x03cu); // ...####..
int timber(vec2 c){
    // The beam she stands on, and rope from it round each pair of logs, drawn tight in the notch.
    vec2 l=berth(vec3(-2.2,.70,0)),r=berth(vec3(2.2,.70,0));
    float y=c.y-floor(mix(l.y,r.y,(c.x-l.x)/(r.x-l.x))+.5);
    if(c.x>=l.x&&c.x<=r.x&&y==0.)return 2;
    for(int i=0;i<4;i++){
        vec2 q=c-floor(berth(vec3((float(i)-1.5)*PITCHED,.70,0))+.5);
        if(q.y>0.&&q.y<4.&&(q.x==0.||q.x==-1.))return 2;
        if(q.y>0.&&q.y<5.&&q.x>-3.&&q.x<2.)return 1;
    }
    if(c.x>=l.x-1.&&c.x<=r.x+1.&&abs(y)<2.)return 1;
    for(int i=0;i<5;i++){
        ivec2 q=ivec2(c-floor(berth(vec3((float(i)-2.)*PITCHED,.26,0))+.5))+4;
        if(q.x<-1||q.x>9||q.y<-1||q.y>9)continue;
        if(q.x>=0&&q.x<9&&q.y>=0&&q.y<9&&(SAWNEND[(i*2%3)*9+q.y]>>uint(8-q.x)&1u)==1u)return 2;
        if(length(vec2(q-4))<5.6)return 1;
    }
    return 0;
}
bool cloth(ivec2 i){return i.x>=0&&i.x<40&&i.y>=0&&i.y<COVER.length()&&(COVER[i.y][i.x/20]>>uint(19-i.x%20)&1u)==1u;}
bool wheel(ivec2 i,bool hind){
    int n=hind?13:11;if(i.x<0||i.y<0||i.x>=n||i.y>=n)return false;
    return ((hind?HIND[i.y]:FORE[i.y])>>uint(n-1-i.x)&1u)==1u;
}
// 0 nothing of hers, 1 ink, 2 moonlight, 3 the dark under her. She heels with the raft in whole pixels, and
// the wheels stay round.
int schooner(vec2 c){
    vec2 at=floor(berth(vec3(-1.05,.55,.62))+vec2(.5,RIDE.y<-.1?.5:-.5));   // the middle of her, on the logs
    vec2 q=c-at;
    for(int k=0;k<2;k++){                                            // the wheels stand in front
        float x=k==0?-11.:9.,n=k==0?11.:13.;
        vec2 w=q-vec2(x-floor(n*.5),1.-n-floor(RIDE.y*.85*x+.5));
        ivec2 i=ivec2(w);if(wheel(i,k==1))return 2;
        if(length(w-floor(n*.5))<n*.5+1.)return 1;
    }
    q.y+=floor(RIDE.y*.85*q.x+.5);q.x-=floor(RIDE.y*(q.y+8.)+.5);
    ivec2 i=ivec2(q)+ivec2(19,25);
    if(cloth(i))return 2;
    if(i.x>4&&i.x<44&&i.y>(i.x<34?12:8)&&i.y<29)return 3;
    for(int k=0;k<9;k++)if(cloth(i+ivec2(k%3-1,k/3-1)))return 1;
    return 0;
}
void raft(vec2 uv){
    int lean=FRAME/4-1;float ph=float(FRAME%4)/4.*TAU,L=float(lean);
    RIDE=vec4(.07*sin(ph),-.15*L+.02*cos(ph),.03*cos(ph+.8),.13*L);
    float push=.5+.35*sin(ph);
    LOCK=vec3(2.55,.98,.10);
    GRIP=vec3(1.82+.10*push,1.66-.06*push,.42);
    vec3 o=normalize(LOCK-GRIP);BLADE=LOCK+o*1.15;
    PEOPLE_PX=.095;
    Pose a=poseStand(0.);
    a.lean=.10+.22*push;a.fr=vec3(-.30,0,-.12);a.fl=vec3(.24,0,.12);a.hip.y=-.07;a.elbow=.5;a.look=vec3(-.3,.05,0);
    vec3 at=vec3(1.40,.55,.50);float turn=.12;
    R=stage(WHO_JONAH,a,at,turn);
    a.hr=vec4(into(R,GRIP+o*.16),1);a.hl=vec4(into(R,GRIP),1);
    R=stage(WHO_JONAH,a,at,turn);R.hk*=1.18;
    vec2 s=vec2(uv.x/PIX+2.,34.+20.-uv.y/PIX-37.5);   // pixels from the vanishing point, y down
    vec3 ro=vec3(0,3,0),rd=normalize(vec3(s.x,-s.y,64.));FOC=1.;
    float miss;PART=0;
    float t=march(ro,rd,3.,14.);
    if(t>0.){ID=1.;DEPTH=t;INK=0.;}
    vec2 c=floor(vec2(uv.x/PIX+36.,20.-uv.y/PIX))-vec2(34,37);
    int g=schooner(c),l=timber(c);if(g==0||g==3&&l>0)g=l;if(g>0){ID=1.;INK=g==2?1.:0.;}
    PART=1;t=graze(ro,rd,miss);
    if(miss<1.05){INK=miss>0.?1.:M==PSKIN?1.:0.;ID=1.;}
    // Her shadow on the water, and the current piling up on the outer logs.
    vec2 w=s-vec2(0,34);
    if(ID==0.&&abs(w.x)<24.&&w.y>-3.&&w.y<3.)ID=1.;
    for(float k=-1.;k<2.;k+=2.){
        float x=w.x*k-24.5-.6*sin(ph),a=sin(ph+k*1.3),dip=1.+.40*L*k;
        float u=x/11.5,top=dip*(6.8+1.3*a)*pow(sat(1.-u),1.25)*(.62+.38*cos((x-1.6+1.2*a)*.95))+.4,low=-3.4*pow(sat(1.-u),.6);
        if(x>0.&&u<1.){
            if(-w.y<top&&-w.y>low){INK=1.;ID=1.;}else if(-w.y<top+1.&&-w.y>low-1.){INK=0.;ID=1.;}
        }
    }
    PART=2;t=graze(ro,rd,miss);
    if(miss<.9){INK=miss>0.?0.:1.;ID=1.;}
}
// ---- rocks -------------------------------------------------------------
// A split boulder of basalt. Its width is 1. The planes are the drawing.
const int STONE=88;
void boulder(vec3 p){
    p-=vec3(0,.02,0);
    float d=dot(p-vec3(.02,.50,0),normalize(vec3(.22,.95,-.12)));
    d=max(d,dot(p,normalize(vec3(-.80,.42,-.42)))-.34);
    d=max(d,dot(p,normalize(vec3(.90,.36,-.25)))-.42);
    d=max(d,dot(p,normalize(vec3(.12,.30,-.94)))-.30);
    d=max(d,dot(p,normalize(vec3(-.45,.72,.50)))-.40);
    d=max(d,dot(p,normalize(vec3(-.15,.90,-.42)))-.46);
    d=max(d,p.z-.35);
    put(d,STONE,p);
}
const float WIDE[6]=float[6](6.,9.,13.,18.,24.,32.);
void rock(vec2 uv){
    int k=FRAME/3;float W=WIDE[k],ph=float(FRAME%3)/3.;
    vec2 q=uv/PIX+vec2(0,9.5),s=q/W;             // from the anchor, y up, in pixels and in rock widths
    float e=atan(30.*(14.+10.*float(k))/64./64.);
    vec3 f=vec3(0,-sin(e),cos(e)),u=vec3(0,cos(e),sin(e)),ro=vec3(s.x,0,0)+u*s.y-f*4.;FOC=1e2;
    float t=march(ro,f,2.,7.);
    if(t>0.&&(ro+f*t).y>-.02){
        vec3 p=ro+f*t,n=normal(p,.004);ID=1.;DEPTH=t;
        // Wet stone takes one hard glint, a slash along the shoulder that faces the light.
        float in_=.40-dot(p,normalize(vec3(-.45,.72,.50)));
        INK=dot(n,normalize(vec3(-.80,.42,-.42)))>.9&&in_>.045&&in_<.20-.12*(p.y-.1)&&p.y>.05?1.:0.;
    }
    // The river heaps up on the near side, splits, and is flung off both shoulders.
    float x=s.x/.60,a=abs(x);if(a>1.)return;
    float foot=-.115*W*sqrt(max(1.-x*x,0.)),big=step(12.,W);
    float run=.5+.5*cos((a*(k>3?2.5:1.7)-ph)*TAU);
    float low=foot-max(.6,.035*W+.045*W*run*big),top=foot+max(.55,.045*W)+W*(.09*run*big+.10)*a*a;
    if(q.y>low&&q.y<top){INK=1.;ID=1.;}
}
// ---- the landing -------------------------------------------------------
// A plank stage on piles, run out from the right bank. All that matters stands at its
// river end, because the bank end slides out of the picture first: a lantern hung out over
// the water from a tall post, and a man beside it with his arm up. Drawn in pixels from the anchor, y up,
// with every pile and plank snapped to the panel. Six distances, far to near.
const float DK_END[6] =float[6](-8.,-20.,-25.,-25.,-25.,-25.);         // the river end
const float DK_TOP[6] =float[6](5.,6.,8.,10.,12.,14.);                  // the planks above the water
const float DK_DEEP[6]=float[6](2.,2.,2.,3.,3.,4.);
const float DK_STEP[6]=float[6](9.,9.,10.,12.,13.,14.);                 // from pile to pile
const float DK_PILE[6]=float[6](1.,1.,2.,2.,3.,3.);
const float DK_LAMP[6]=float[6](6.,9.,16.,20.,23.,26.);               // the arm the lamp hangs from, above the planks
const float DK_POST[6]=float[6](3.,5.,8.,10.,10.,10.);                   // and where its post stands
const float DK_MAN[6] =float[6](7.,10.,13.,16.,17.,18.);                // where he stands, from the river end
const int HAIL_AT[7]=int[7](0,7,16,30,47,66,88),HAIL_W[6]=int[6](5,7,9,12,14,14);
const uint HAIL[88]=uint[88](             // the man, a row to a line, six times over
    0x0001u, // ....#
    0x0009u, // .#..#
    0x001du, // ###.#
    0x0002u, // ...#.
    0x000cu, // .##..
    0x0008u, // .#...
    0x0014u, // #.#..
    0x0001u, // ......#
    0x0019u, // ..##..#
    0x003du, // .####.#
    0x0002u, // .....#.
    0x003cu, // .####..
    0x0058u, // #.##...
    0x0018u, // ..##...
    0x0024u, // .#..#..
    0x0024u, // .#..#..
    0x0001u, // ........#
    0x0071u, // ..###...#
    0x0073u, // ..###..##
    0x00fau, // .#####.#.
    0x0002u, // .......#.
    0x0066u, // ..##..##.
    0x00fcu, // .######..
    0x01f0u, // #####....
    0x0170u, // #.###....
    0x0070u, // ..###....
    0x0050u, // ..#.#....
    0x0050u, // ..#.#....
    0x0050u, // ..#.#....
    0x00d8u, // .##.##...
    0x0003u, // ..........##
    0x01e3u, // ...####...##
    0x01e6u, // ...####..##.
    0x07fau, // .########.#.
    0x0006u, // .........##.
    0x0186u, // ...##....##.
    0x018cu, // ...##...##..
    0x07fcu, // .#########..
    0x0ff0u, // ########....
    0x0be0u, // #.#####.....
    0x0be0u, // #.#####.....
    0x0be0u, // #.#####.....
    0x0360u, // ..##.##.....
    0x0360u, // ..##.##.....
    0x0360u, // ..##.##.....
    0x0360u, // ..##.##.....
    0x0770u, // .###.###....
    0x0003u, // ............##
    0x03c3u, // ....####....##
    0x03c6u, // ....####...##.
    0x0ff6u, // ..########.##.
    0x0006u, // ...........##.
    0x030eu, // ....##....###.
    0x030cu, // ....##....##..
    0x0ffcu, // ..##########..
    0x1ff8u, // .##########...
    0x17e0u, // .#.######.....
    0x17e0u, // .#.######.....
    0x17e0u, // .#.######.....
    0x07e0u, // ...######.....
    0x0660u, // ...##..##.....
    0x0660u, // ...##..##.....
    0x0660u, // ...##..##.....
    0x0660u, // ...##..##.....
    0x0660u, // ...##..##.....
    0x0e70u, // ..###..###....
    0x0003u, // ............##
    0x03c3u, // ....####....##
    0x03c6u, // ....####...##.
    0x03c6u, // ....####...##.
    0x0ff6u, // ..########.##.
    0x0006u, // ...........##.
    0x030eu, // ....##....###.
    0x038cu, // ....###...##..
    0x0ffcu, // ..##########..
    0x1ff8u, // .##########...
    0x17e0u, // .#.######.....
    0x17e0u, // .#.######.....
    0x17e0u, // .#.######.....
    0x17e0u, // .#.######.....
    0x07e0u, // ...######.....
    0x0660u, // ...##..##.....
    0x0660u, // ...##..##.....
    0x0660u, // ...##..##.....
    0x0660u, // ...##..##.....
    0x0660u, // ...##..##.....
    0x0660u, // ...##..##.....
    0x0e70u); // ..###..###....
bool slab(vec2 p,float x0,float y0,float x1,float y1){return p.x>=x0&&p.x<x1&&p.y>=y0&&p.y<y1;}
bool hail(ivec2 q,int k){
    int h=HAIL_AT[k+1]-HAIL_AT[k];
    return q.x>=0&&q.x<HAIL_W[k]&&q.y>=0&&q.y<h&&(HAIL[HAIL_AT[k+1]-1-q.y]>>uint(HAIL_W[k]-1-q.x)&1u)==1u;
}
// 7 pixels across for the three near ones, 5 and 3 for the others: ring, cap, bright glass, foot.
const uint GLASS[17]=uint[17](
    0x08u,0x1cu,0x00u,0x3eu,0x7fu,0x7fu,0x7fu,0x3eu,0x00u,0x3eu,
    0x04u,0x0eu,0x1fu,0x1fu,0x1fu,0x0eu,0x00u);
bool lantern(ivec2 q,int k){
    if(k<2)return q.x>=0&&q.x<3&&q.y>=0&&q.y<(k<1?3:4);
    int w=k<3?5:7,h=k<3?6:10;
    return q.x>=0&&q.x<w&&q.y>=0&&q.y<h&&(GLASS[(k<3?10:0)+q.y]>>uint(w-1-q.x)&1u)==1u;
}
void dock(vec2 uv){
    int k=FRAME;vec2 p=uv/PIX+vec2(2.,20.);                             // whole numbers are the edges of pixels
    p=floor(p)+.5;
    float e=DK_END[k],top=DK_TOP[k],deep=DK_DEEP[k],w=DK_PILE[k];
    // Piles with a lick of white water at the foot. Every other one stands up past the planks.
    for(int i=0;i<6;i++){
        float x=e+1.+float(i)*DK_STEP[k],y=top+(k>1&&(i&1)==1?deep+2.:0.);if(x>28.)break;
        if(slab(p,x-1.,-1.,x+w+1.,y+1.)){ID=1.;INK=slab(p,x,0.,x+w,y)?1.:0.;}
        if(slab(p,x-2.-step(2.,w),0.,x+w+1.,1.)){ID=1.;INK=1.;}
    }
    // The planks, seen a little from above, and the black under them.
    if(slab(p,e-1.,top-deep-1.,29.,top+1.)){
        if(!slab(p,e-1.,top,29.,top+1.)||INK==0.)INK=slab(p,e,top-deep,29.,top)?1.:0.;ID=1.;
        float gap=k>3?7.:k>1?6.:5.;
        if(k>1&&mod(p.x-.5-e+floor(p.y-top+deep),gap)==gap-1.&&p.y>top-deep+1.)INK=0.;
    }
    // The post, its arm out over the water, and the lantern on the end of it.
    float x=e+DK_POST[k],b=k<3?1.:2.,t=top+DK_LAMP[k],arm=k<2?0.:k<3?6.:7.;   // too small for an arm, it sits on top
    if(slab(p,x-1.,top-1.,x+b+1.,t+1.)||slab(p,x-arm-1.,t-b-1.,x+b+1.,t+1.)){
        ID=1.;INK=slab(p,x,top-1.,x+b,t)||slab(p,x-arm,t-b,x+b,t)?1.:0.;}
    ivec2 g=ivec2(floor(vec2(p.x-(x-arm)+(k<3?1.:2.),(k<2?t+3.+float(k):t-b)-p.y)));          // from the ring it hangs by, y down
    bool glow=false,near=false;
    for(int i=0;i<9;i++){bool l=lantern(g+ivec2(i%3-1,i/3-1),k);near=near||l;if(i==4)glow=l;}
    if(glow){INK=1.;ID=1.;}else if(near&&!(INK==1.&&ID==1.)){INK=0.;ID=1.;}
    ivec2 m=ivec2(p-vec2(e+DK_MAN[k],top));
    if(hail(m,k)){INK=1.;ID=1.;}
    else if(p.y>top)for(int i=0;i<9;i++)if(hail(m+ivec2(i%3-1,i/3-1),k)){INK=0.;ID=1.;}
}
// ---- trout -------------------------------------------------------------
// Drawn along its spine. t runs 0 at the lip to 1 at the tail, v across, back
// negative, both in body lengths. Light comes down from the surface, so the
// back wears one bright edge over its black saddle and the flank is silver.
void trout(vec2 q,float L,float phase,float swing,float curl){
    float t=q.x/L,bend=swing*(.25+t*t*1.6)*sin(TAU*(t*.85-phase))+curl*sin(PI*sat(t)*1.15);
    float v=q.y/L-bend,px=1./L;
    if(t<-.02||t>1.03)return;
    float fat=L<18.?1.32:L<28.?1.12:1.;
    float s=pow(sin(PI*pow(sat(t*.93+.012),.60)),.80);
    float up=(.100*s+.022)*fat,dn=(.118*s+.022)*fat;
    float body=max(max(-v-up,v-dn),t-.90);
    // Forked tail.
    float y=abs(v),fan=max(max(y-.030-1.05*(t-.82),.82-t),t-.91-.55*min(y,.17));
    // Fins stand off the edge of the body: a sail on the back, two hands below.
    float o=-v-up,u=v-dn;
    float fins=max(-o-.03,o-.095*fat*sat((t-.33)/.06)*sat((.58-t)/.16));
    if(L>18.)fins=min(fins,max(-u-.03,u-.075*sat((t-.60)/.04)*sat((.74-t)/.10)));
    fins=min(fins,max(-u-.03,u-.080*fat*sat((t-.27)/.10)*sat((.42-t)/.05)));
    if(min(min(body,fan),fins)>0.)return;
    ID=1.;INK=1.;
    if(body<0.&&t<.86){
        float back=-up+max(.030,1.25*px);
        float saddle=-.012-.012*sin(t*9.);
        // Three bold marks hang from the saddle. The smallest fish has room for one.
        float m=(t-.27)/.18;
        if(L<18.){if(length(vec2(max(abs(t-.50)-.13,0.),v+.03))<.95*px)INK=0.;}
        else{
            if(m>0.&&m<3.)saddle=max(saddle,.052*sqrt(max(0.,1.-pow((fract(m)-.5)/.27,2.))));
            if(t>.235&&v<saddle&&v>back)INK=0.;
        }
        // Cheek and eye.
        if(L>18.&&abs(length(vec2(t-.10,v*.85))-.125)<.55*px&&t>.12)INK=0.;
        if(length(vec2(t-(L>30.?.085:L<18.?.15:.095),v+.026))<(L>30.?1.15:.9)*px)INK=0.;
        if(L>18.&&t<.07&&abs(v-.030-.25*t)<.52*px)INK=0.;              // the mouth
    }
}
void fishy(vec2 uv,float L,float face,vec2 at){
    vec2 q=vec2(uv.x,-uv.y)/PIX-at;                    // from the anchor, y down
    float k=float(FRAME);
    if(FRAME<4)trout(vec2((L*.5)-q.x*face,q.y),L,k/4.,.055,0.);
    else{                                               // on the hook: lip at the anchor, tail lashing
        float c=FRAME==4?1.:-1.;
        trout(vec2(q.y+.5,-q.x*face),L*(L>30.?.93:1.),.15+.5*step(4.5,k),.05,.15*c);
    }
}
// ---- Emmet -------------------------------------------------------------
// y down from the anchor. The water lies three rows above it.
void angler(vec2 uv){
    vec2 q=vec2(uv.x,-uv.y)/PIX-vec2(16.,5.);
    bool fight=FRAME>1;float b=float(FRAME&1),d=1e3;
    // A clinker skiff, bow towards the line.
    float x=(q.x+21.5)/13.5,sheer=-5.4-1.7*x*x-.9*x+(fight?.8*x:0.),keel=.2-3.2*pow(abs(x),3.)+(fight?.6:0.);
    float hull=max(max(sheer-q.y,q.y-keel),(abs(x)-1.)*13.5);
    d=min(d,hull);
    vec2 hip=vec2(-22.,-5.5),neck=fight?vec2(-26.2,-9.6-.3*b):vec2(-21.,-9.8-.3*b),head=neck+(fight?vec2(-.5,-2.2):vec2(.9,-2.3));
    vec2 hand=fight?vec2(-18.6,-8.8+.5*b):vec2(-15.4,-8.);
    d=min(d,sdLimb(q,hip,neck,2.6,2.0));
    d=min(d,length((q-head)*vec2(1.,.95))-2.1);
    d=min(d,sdLimb(q,head+vec2(-1.4,-1.1),head+vec2(4.,-.7),1.2,.55));        // the peak of his cap
    d=min(d,sdLimb(q,neck+vec2(.6,1.6),hand,1.1,.9));
    vec2 tip=fight?vec2(.5,-5.6+.8*b):vec2(.5,-13.+.5*b),mid=fight?vec2(-7.+.5*b,-21.5):vec2(-8.,-9.);
    d=min(d,sdBez(vec3(q,0),vec3(hand,0),vec3(mid,0),vec3(tip,0),.85,.55));
    d=min(d,sdSeg(q,tip,vec2(.5,-4.))-.5);
    if(d<0.){ID=1.;INK=0.;}
    // Braces and shirt, a chip of low sun, and the wet strake along the hull.
    float br=sdSeg(q,mix(hip,neck,.35)+vec2(1.2,0),neck+vec2(.8,.6))-.62;
    if(br<0.&&ID==1.)INK=1.;
    if(hull<-1.&&abs(q.y-sheer-2.)<.6&&abs(x+.02)<.84)INK=1.;
}
// ---- the blow ----------------------------------------------------------
// The raft strikes, and the river comes up over the logs: five tongues of water, broad at
// the root and torn to a point, thrown outwards, no two the same. The two behind go up
// first, the three in front of them are parted from them by a cut of black.
// 0 bursts out flat, 1 and 2 stand up, 3 leans over and breaks, 4 and 5 run off.
// Pixels from the anchor, y up.
const vec4 TONGUE[5]=vec4[5](            // root, how far the tip is thrown out, how high, half its width at the root
    vec4(-5.,-6.,20.,5.),vec4(6.,6.,17.,5.),vec4(-10.,-11.,11.5,5.),vec4(1.5,1.,12.5,4.6),vec4(11.,11.,9.,4.6));
const vec3 DROP[18]=vec3[18](            // three a frame, and how big
    vec3(-19.,9.,0.),vec3(18.,8.,0.),vec3(0.,0.,0.),
    vec3(-17.5,15.,1.7),vec3(17.5,14.5,1.7),vec3(3.5,17.5,1.4),
    vec3(-21.,14.5,1.7),vec3(20.,15.5,1.9),vec3(4.,18.5,1.4),
    vec3(-22.,8.5,1.5),vec3(-4.,15.5,1.7),vec3(21.5,10.5,1.8),
    vec3(-13.,8.,1.6),vec3(5.5,10.5,1.5),vec3(16.5,6.5,1.7),
    vec3(-15.5,3.5,1.2),vec3(6.5,4.5,1.4),vec3(50.,0.,0.));
float tongue(vec2 p,vec4 f,int k,float grow){
    const float rise[4]=float[4](.50,.93,1.,.60),out_[4]=float[4](.85,.90,1.15,1.35),fat[4]=float[4](1.15,1.05,.86,.72);
    float h=f.z*rise[k],t=p.y/h;if(t>1.+grow/h||p.y<-3.)return 0.;t=max(t,0.);
    float x=f.x*(1.+.06*float(k))+f.y*out_[k]*(k==0?t:t*t*(1.35-.35*t));       // up, then curling over
    float s=sign(f.y),w=f.w*fat[k]*pow(max(1.-t,0.),.85),u=(p.x-x)*s;
    w-=step(u,0.)*1.1*smoothstep(.15,.5,t)*step(fract(t*2.3+f.x*.31),.45);   // torn on the inside of the curl
    return step(abs(u),w+.35+grow);
}
void splash(vec2 uv){
    vec2 p=uv/PIX+vec2(0,8.);p=floor(p)+.5;int k=FRAME;
    if(k<4){
        for(int i=0;i<5;i++){
            if(i>1&&p.y>4.&&INK==1.&&tongue(p,TONGUE[i],k,1.)>.5)INK=0.;
            if(tongue(p,TONGUE[i],k,0.)>.5){INK=1.;ID=1.;}
        }
        const float wide[4]=float[4](18.,18.,19.,21.),heap[4]=float[4](4.5,4.6,3.8,3.0);  // the heap they stand in
        float x=p.x/wide[k];if(abs(x)<1.&&p.y<heap[k]*sqrt(1.-x*x)&&p.y>-2.6*sqrt(1.-x*x)){INK=1.;ID=1.;}
    }else{                                       // what is left runs off the logs, thin and ragged
        float x=p.x/(k>4?20.:22.5),e=sqrt(max(0.,1.-x*x)),n=.5+.5*sin(p.x*.62+1.),m=.5+.5*sin(p.x*.41+2.6);
        float hi=k>4?.2+1.2*n:2.6+2.4*n*n,lo=-3.;
        if(abs(x)<1.&&p.y<hi*e&&p.y>lo&&(k<5||abs(x)>.62+.1*m)){INK=1.;ID=1.;}
    }
    for(int i=0;i<3;i++){                        // drops, their tails pointing back to where they came from
        vec3 f=DROP[k*3+i];if(f.z<=0.)continue;
        vec2 v=normalize(vec2(f.x*.7,k<2?14.:k<3?2.:-12.));
        if(sdLimb(p,f.xy,f.xy-v*2.4,f.z*.8,.35)<0.){INK=1.;ID=1.;}
    }
}
void shoot(vec2 uv){
    if(SHOT==0)raft(uv);
    if(SHOT==1)rock(uv);
    if(SHOT==2)dock(uv);
    if(SHOT==3)fishy(uv,15.,1.,vec2(.5,-5.5));
    if(SHOT==4)fishy(uv,25.,-1.,vec2(.5,-10.5));
    if(SHOT==5)fishy(uv,37.,1.,vec2(.5,-12.5));
    if(SHOT==6)angler(uv);
    if(SHOT==7)splash(uv);
}
#include "head.glsl"
