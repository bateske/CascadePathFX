// The twelve decisions of the road. Wide, low frames, 4:1, between two lines of
// type. Each is a held shot with one thing going wrong in it. Six seconds, seamless.
//@ loop incident-00 frames=192 size=128,32 arg=0 fps=31.25 sharp=.8 key=-.7,.7
//@ loop incident-01 frames=192 size=128,32 arg=1 fps=31.25 sharp=.9 key=-.7,.7
//@ loop incident-02 frames=192 size=128,32 arg=2 fps=31.25 sharp=.9 key=-.3,1
//@ loop incident-03 frames=192 size=128,32 arg=3 fps=31.25 sharp=.9 key=-.7,.7
//@ loop incident-04 frames=192 size=128,32 arg=4 fps=31.25 sharp=.7 key=.7,.7
//@ loop incident-05 frames=192 size=128,32 arg=5 fps=31.25 sharp=.8 key=-.7,.7
//@ loop incident-06 frames=192 size=128,32 arg=6 fps=31.25 sharp=.9 key=-.7,.7
//@ loop incident-07 frames=192 size=128,32 arg=7 fps=31.25 sharp=.9 key=-.7,.7
//@ loop incident-08 frames=192 size=128,32 arg=8 fps=31.25 sharp=.7 key=-.7,.7
//@ loop incident-09 frames=192 size=128,32 arg=9 fps=31.25 sharp=.9 key=-.7,.7
//@ loop incident-10 frames=192 size=128,32 arg=10 fps=31.25 sharp=.9 key=-.7,.7
//@ loop incident-11 frames=192 size=128,32 arg=11 fps=31.25 sharp=.8 key=-.7,.7
#include "core.glsl"
// Which picture. ARG picks it; a proof can fix it to compile only one.
#ifndef TAKE
#define TAKE ARG
#endif
// The props breathe on T. Here T is a clock that swings out and back once a loop,
// so whatever they do, the last frame runs into the first. Fire keeps the real clock.
float clockT(){return T;}
float TT=0.;
#define T TT
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "faces.glsl"
#include "wild.glsl"
#include "fire.glsl"
const int GROUND=90,PLANK=91,BLADE=92,CROSS=93,CLOTHES=100,TIN=101,HULK=104,ROCK=105;
float osc(float k,float ph){return sin(TAU*(k*U+ph));}         // whole beats a loop only
vec2 orb(float r){return r*vec2(cos(TAU*U),sin(TAU*U));}         // a step through noise that comes home again

// ---- pen and ink -------------------------------------------------------
// Some of these pictures are drawn straight on the panel. panel() counts in OLED
// pixels from the lower left corner. A shape is a ring of points with a curve run
// through them, so every contour flows. Points close together make a corner.
vec2 panel(vec2 uv){return (uv+vec2(1.,.25))/PIX;}
int crosses(vec2 p,vec2 a,vec2 b,vec2 c){                       // how often the bow a-b-c passes to the right of p
    a-=p;b-=p;c-=p;
    if(max(a.x,max(b.x,c.x))<0.||min(a.y,min(b.y,c.y))>0.||max(a.y,max(b.y,c.y))<0.)return 0;
    float A=a.y-2.*b.y+c.y,B=b.y-a.y,h;int n=0;
    if(abs(A)<1e-4){float t=-a.y/(2.*B);if(t>=0.&&t<1.&&mix(mix(a.x,b.x,t),mix(b.x,c.x,t),t)>0.)n++;return n;}
    h=B*B-A*a.y;if(h<0.)return 0;h=sqrt(h);
    for(int i=0;i<2;i++){float t=(i==0?-B-h:h-B)/A;if(t>=0.&&t<1.&&mix(mix(a.x,b.x,t),mix(b.x,c.x,t),t)>0.)n++;}
    return n;
}
#define RING(P,N,p) {int k_=0;for(int i=0;i<N;i++)k_+=crosses(p,(P[(i+N-1)%N]+P[i])*.5,P[i],(P[i]+P[(i+1)%N])*.5);return (k_&1)==1;}
// A brush stroke from a over b to c, r thick in the middle and drawn out to nothing at both ends.
float brush(vec2 p,vec2 a,vec2 b,vec2 c,float r){
    float d=1e3;vec2 o=a;
    for(int i=1;i<=10;i++){
        float t=float(i)/10.;vec2 e=mix(mix(a,b,t),mix(b,c,t),t),v=e-o,w=p-o;float h=sat(dot(w,v)/dot(v,v)),k=t-.1+.1*h;
        d=min(d,length(w-v*h)-r*sqrt(max(4.*k*(1.-k),.02)));o=e;
    }
    return d;
}
void lay(float ink,float id,float near,float rim){INK=ink;ID=id;DEPTH=near;RIM=rim;SPECK=0.;}

// ---- the set -----------------------------------------------------------
// shoot() fills these in, scene() builds from them. LAY is the pane of glass being
// painted: 0 the set in metres, 1 the close-up in head units of ten centimetres.
int LAY=0;bool HIDE=false;                                     // HIDE: things that only cast a shadow
int TEAM=0,TEAMACT=0,NR=0;vec3 WAT=vec3(0);float WD=0.,WS=0.,WW=1.,TEAMK=1.,WGK=1.;
vec3 RAT[3],RHEAD[3];float RFACE[3],RSEED[3];
vec3 SA[2],SB[2],SM[2];int NS=0;                                     // shovels, grip and blade
Face FA;vec3 FAT=vec3(0);float FATURN=0.;
const float TEAMRUN=4.96*4.;
vec3 HELD=vec3(0);float GAPE=0.,JOY=0.,REACHA=0.,CURL=0.;               // what is between Ida's finger and thumb, her smile, her wrist

float land(vec2 p){
    float z=max(p.y-.8,0.);
    if(TAKE==1)return .09*noise(p.x*1.7+2.)+.05*noise(p.x*7.)-.02-.05*z*z;
    if(TAKE==2)return .16+.16*ease(-4.,3.,p.x)+.14*noise(p.x*.9+3.)+.08*noise(p.x*3.3)-.10*max(p.y-3.,0.);
    if(TAKE==4)return .05*noise(p)-.05-.18*ease(.05,-.55,p.y);    // they stand lower than it does, with the fire over their hats
    if(TAKE==6)return .06*noise(p*2.3)+.05*noise(p.x*5.)-.08;
    if(TAKE==7)return .42*p.y+.20*exp(-4.*len2((p-vec2(-.95,-.10))*vec2(.62,1.1)));
    return 0.;
}
void shovel(vec3 p,vec3 a,vec3 b){                             // a the grip, b the tip of the blade
    vec3 d=normalize(b-a),q=p-b;float L=length(b-a),x=dot(p-a,d);
    if(sdSeg(p,a,b)>.4){put(sdSeg(p,a,b)-.2,BLADE,p);return;}
    put(sdCap(p,a,b-d*.28,.030),PLANK,p);
    vec3 u=normalize(cross(d,vec3(0,0,1))),r=p-a-d*x;
    put(sdBox(vec3(x-L+.19,dot(r,u),dot(r,cross(d,u))),vec3(.18,.03,.14))-.015,BLADE,p);
}
// The wheel that let go: a felloe gone out of the rim, one spoke snapped short
// and its other half still hanging from the iron.
float SWING=0.;
void ruin(vec3 p){
    const float R=.78;vec3 q=p-vec3(0,R-.05,0);q.xy=rot(.10)*q.xy;
    float r=length(q.xy),a=atan(q.y,q.x);
    if(max(r-R,abs(q.z)-.2)>.4){put(max(r-R,abs(q.z)-.2),HULK,q);return;}
    const float G=.66;float ga=abs(a-G);                       // the gap, up towards the man
    float ring=length(max(abs(vec2(r-R+.055,q.z))-vec2(.052,.05),0.))-.012;
    ring=max(ring,(.30+.07*sin(r*90.)-ga)*r);
    put(ring*.8,HULK,q);
    put(max(r-.15,abs(q.z)-.15),HULK,q);
    float k=TAU/11.,j=(a-G)/k,i=floor(j+.5),b=(j-i)*k;
    vec2 e=r*vec2(cos(b),sin(b));
    float w=.036+.012*smoothstep(.45,.1,e.x);
    float sp=length(vec2(max(abs(e.x-.38)-.34,0.),length(vec2(e.y+.012*sin(i*3.1)*sin(e.x*4.),q.z))))-w;
    if(abs(i)<.5)sp=max(sp,e.x-.40+.35*e.y+.03*sin(e.y*90.));  // snapped
    put(sp*.85,HULK,q);
    vec2 h=vec2(cos(G+.42),sin(G+.42))*(R-.07);vec2 d=q.xy-h;d=rot(-SWING+.25)*d;
    put(sdLimb(vec3(d,q.z+.03),vec3(0,.0,0),vec3(.0,-.40,0),.040,.016)*.9,HULK,q);
}
void scene0(vec3 p){
    if(TAKE!=7&&TAKE!=9&&TAKE!=3)put((p.y-land(p.xz))*.8,GROUND,p);
    if(TAKE==6){                                                 // what came down in the night
        const vec4 B[7]=vec4[7](vec4(-2.85,.70,.6,1.15),vec4(-1.30,.42,-.2,.72),vec4(-4.7,1.35,1.2,1.45),vec4(-2.1,.15,-1.1,.46),vec4(-.50,.10,.3,.38),vec4(-4.0,.15,-1.,.62),vec4(-1.75,1.25,1.3,.55));
        for(int i=0;i<7;i++){
            vec3 q=p-B[i].xyz;float r=B[i].w,b=length(q)-r*1.25;
            if(b>.3){put(b,ROCK,q);continue;}
            float d=-9.;
            for(int j=0;j<11;j++){                               // a stone is what is left inside a few cuts
                vec3 h=hash3(vec3(float(j)+.5,float(i)*3.1+2.,4.));
                float z=1.-2.*(float(j)+.5)/11.,a=float(j)*2.4+h.x*1.1,k=sqrt(1.-z*z);
                d=smax(d,dot(q,vec3(cos(a)*k,z,sin(a)*k))-r*(.74+.22*h.y),.03*r);
            }
            put(d*.95,ROCK+i,q);
        }
    }
    if(TAKE==7){
        if(!HIDE){                                               // only their shadow is in the picture
            vec3 w=(p-WAT)/WGK;w.x=-w.x;wagon(w,WD,WS,WW);teamAndTongue(w,WD,TEAM,TEAMACT,TEAMK);D*=WGK;
        }
        put((p.y-land(p.xz))*.8,GROUND,p);
        vec3 q=p-vec3(-1.02,.0,.02);q.xy=rot(-.17)*q.xy;
        if(HIDE){
            put(sdBox(q-vec3(0,.45,0),vec3(.066-.012*q.y,.72,.035))-.012,CROSS,q);
            q.y-=.80;q.xy=rot(.10)*q.xy;q.z+=.06;put(sdBox(q,vec3(.40,.062-.016*q.x,.030))-.012,CROSS,q.yxz);
        }
        if(HIDE)for(int i=0;i<10;i++){                           // stones to keep the wolves off
            float f=float(i),k=f<6.?0.:1.;vec3 h=hash3(vec3(f,5.,1.));
            vec2 at=k<.5?vec2(-1.62+.27*f,-.36+.05*h.y):vec2(-1.44+.29*(f-6.),-.16);
            vec3 e=p-vec3(at.x,land(at)+.055+.03*h.x,at.y);e.xy=rot((h.z-.5)*.7)*e.xy;
            put(sdEll(e,vec3(.135+.035*h.y,.085+.03*h.z,.11))*.8,ROCK+i,e);
        }
    }
    if(TAKE==3){                                                 // the empty yoke, on a chain from out of the frame
        vec3 q=p-vec3(1.12,1.90,.4);q.xy=rot(-SWING)*q.xy;q.y+=.36;q.xz=rot(.22+.9*SWING)*q.xz;
        float b=sdBox(q,vec3(.75,.45,.2));
        if(b>.3)put(b,HULK,q);else{
            float x=abs(q.x),d=length(vec2(max(x-.72,0.),length(vec2(q.y-.05*cos(x*8.)+.06*x*x,q.z))))-.066-.020*smoothstep(.22,.0,abs(x-.42));
            vec2 h=vec2(x-.42,q.y+.34);
            float r=h.y>0.?abs(abs(h.x)-.165):abs(length(h)-.165);
            d=min(d,max(length(vec2(r,q.z))-.034,q.y-.10));
            d=min(d,sdTorus((q+vec3(0,-.12,0)).xzy,.05,.022));
            put(d*.8,HULK,q);
            put(max(length(vec2(abs(q.x+.02*sin(q.y*40.)),q.z))-.030-.012*sin(q.y*62.),.15-q.y)*.7,HULK,q);
        }
        return;
    }
    if(TAKE==4){                                                 // hoops and running gear, black against what is eating them
        vec3 q=p-vec3(.35,0,1.);q.x=-q.x;
        float b=sdBox(q-vec3(0,1.6,0),vec3(2.9,1.7,1.));if(b>1.)put(b,HULK,q);else{
            put(sdBox(q-vec3(0,1.12-.035*q.x*q.x,0),vec3(1.85,.24,.55))-.03,HULK,q);
            for(int i=0;i<5;i++){
                float f=float(i),x=-1.72+.86*f;vec3 h=q-vec3(x+(x*.13+.05*sin(f*2.3))*(q.y-1.2),1.35,0);
                float arch=length(vec2(h.x,length(vec2(h.z,max(h.y,0.)*.47))-.62))-.062;
                if(i==2)arch=max(arch,h.y-.85+.3*h.z);           // one has burnt through
                put(max(arch,-h.y-.2)*.8,HULK,q);
            }
            // rags of the cover still hanging off the tail
            float rag=max(abs(length(vec2(q.z,max(q.y-1.35,0.)*.47))-.62)-.03,max(q.x+.70+.34*noise(vec2(q.y*3.1,3.))-.2*(q.y-2.),-q.x-2.0));
            rag=max(rag,2.05+.45*noise(vec2(q.x*4.,9.))-q.y);put(rag*.6,HULK,q);
            for(int i=0;i<2;i++){
                float R=i==0?.74:.60;vec3 w=q-vec3(i==0?-1.25:1.32,R,-.78);float r=length(w.xy),k=TAU/(i==0?10.:7.),a=(fract(atan(w.y,w.x)/k+.2)-.5)*k;
                float d=length(max(abs(vec2(r-R+.06,w.z))-vec2(.045,.04),0.))-.015;
                d=min(d,length(vec2(max(abs(r*cos(a)-R*.5)-R*.45,0.),length(vec2(r*sin(a),w.z))))-.045);
                put(min(d,max(r-.14,abs(w.z)-.15))*.9,HULK,q);
            }
            put(sdCap(q,vec3(1.8,.62,0),vec3(2.5,.40,-.1),.06),HULK,q);
        }
        for(int i=0;i<2;i++){                                    // a wet blanket each
            vec3 e=p;e.z=SA[i].z+(e.z-SA[i].z)*.35;
            put(sdBez(e,SA[i],SM[i],SB[i],.055,.105)*.8,CLOTHES,p);
        }
    }
    if(TAKE==10)put(sdBez(p,SA[0],SA[0]+vec3(.9,-.45+.10*osc(3.,.2),0),vec3(-4.95,1.12,-.45),.05,.05)*.9,HULK,p);
    if(TAKE==9){                                                 // the cup
        vec3 q=p-SA[0]-vec3(-.055,.03,0);q.xy=rot(1.9*SB[0].x)*q.xy;
        put(sdCyl(q-vec3(0,.02,0),.070,.075)-.008,TIN,q);
    }
    if(TAKE==1)ruin(p-vec3(-.80,-.02,.0));
    if(TAKE==6)for(int i=0;i<NS;i++)shovel(p,SA[i],SB[i]);
    if(TAKE!=2&&CASTN>0)company(p);
    vec3 q=p-WAT;q.x=-q.x;
    if(TAKE==1||TAKE==10)wagon(q,WD,WS,WW);
    if(TAKE==10||TAKE==6)teamAndTongue(q,WD,TEAM,TEAMACT,TEAMK);
    if(TAKE==2)for(int i=0;i<NR;i++){
        vec3 r=p-RAT[i];r.xz=rot(RFACE[i])*r.xz;bsHead=RHEAD[i];
        horseman(r,0.,HORSE_STAND,1.,RSEED[i],BARE);
        vec3 b=r-vec3(rHead+vec2(-.01,.10),0);                 // a brim the panel can see
        put(sdCyl(b,.33,.05)*.8,RIDER,r);
        if(i==0)put(sdLimb(r,vec3(rRoot+vec2(.16,.12),-.30),vec3(rRoot+vec2(1.02,1.12),-.30),.065,.045),TACK,r);  // butt on his thigh
    }
}
void scene1(vec3 p){
    if(TAKE==5)ida(faceTurn(p-FAT,FATURN),FA);
    if(TAKE==11){
        vec3 q=(p-vec3(-3.72,-1.17,5.))*1.12;                     // ours, who have not looked round yet
        person(q,CAST[1]);person(q,CAST[2]);D/=1.12;
    }
}
void scene(vec3 p){if(TAKE==5||TAKE==11)scene1(p);else scene0(p);}

// ---- the camera --------------------------------------------------------
// A long lens at eye height h, looking level at `at` from d metres. px metres to an OLED pixel.
Cam level(vec3 at,float h,float d,float px){return lens(vec3(at.x,h,at.z-d),at,d*PIX/px);}
Pose still(float t){Pose a=poseStand(t);a.blink=0.;return a;}
Cam C;float NEAR,FAR,EPS=.004,REACH=5.;vec3 L=vec3(0,1,0);bool POINT=false;   // POINT: L is where the flame stands

// Everything a pane needs before a ray is sent through it.
void dress(vec2 uv){
    float px;
    if(TAKE==1){                                                 // breakdown
        px=.049;C=level(vec3(.80,.80,0),.40,7.,px);NEAR=2.;FAR=30.;
        PEOPLE_PX=wgPx=px;L=normalize(vec3(-.80,.30,-.50));
        float sigh=.5-.5*cos(TAU*U);
        Pose a=poseKneel(0.);a.low=.56;a.lean=.42+.14*sigh;a.look=vec3(.10*osc(1.,.3),-.30-.30*sigh,0);
        a.hl=vec4(.54,.0-.05*sigh,.0,0);a.hr=vec4(.20,-.42,.0,0);a.breath=osc(2.,0.);SWING=.22*osc(3.,0.)+.08*osc(1.,.3);
        CASTN=1;CAST[0]=stage(WHO_JONAH,a,vec3(.72,0,-.1),PI);
        WAT=vec3(6.1,-.1,7.);wgDrop=-1.;wgInk=.7;wgGear=0.;wgTongue=0.;WW=0.;
        float e=uv.x-.28;                                        // weather coming over the hill behind them
        INK=step(uv.y,.27+.08*(1.-ease(-.55,-.30,e))-.16*ease(-.28,-.06,e)-.27*ease(.0,.40,e)-.050*abs(sin(uv.x*8.5+.8+.10*osc(1.,0.)))+.05*noise(vec2(uv.x*7.,2.)+orb(.12)));
    }else if(TAKE==2){                                           // night riders
        px=.094;C=level(vec3(.55,1.76,0),1.0,11.,px);NEAR=6.;FAR=30.;
        bsPx=px;NR=3;
        float jib=bump(.08,.16,.18,.27,U)+.8*bump(.27,.33,.35,.46,U);       // the leader's horse does not like standing
        RAT[0]=vec3(-.9+.10*jib,.0+.05*jib,-2.0);RFACE[0]=PI-.12;RSEED[0]=1.7;RHEAD[0]=vec3(.30*osc(1.,.5),.75*jib-.10,0);
        RAT[1]=vec3(2.35,.26,.8);RFACE[1]=PI+.30;RSEED[1]=.3;RHEAD[1]=vec3(.55*osc(1.,.1),.25*osc(1.,.6),0);
        RAT[2]=vec3(5.0,.20,2.2);RFACE[2]=PI+.1+.05*osc(1.,.2);RSEED[2]=2.9;RHEAD[2]=vec3(.35*osc(1.,.7),.55*bump(.55,.62,.68,.80,U),0);
        INK=disc(uv,vec2(-.02,-.12),.84)*step(uv.x,.805);
        float in_=-.60+.04*osc(1.,0.)-uv.x;                     // cloud lying in along the edge of the moon
        INK*=step(max(.045*sqrt(sat(in_*4.))-abs(uv.y-.075-.012*sin(uv.x*11.)),.028*sqrt(sat((in_-.07)*5.))-abs(uv.y+.035)),0.);
    }else if(TAKE==3){                                           // ox wandered off
        px=.0285;C=level(vec3(0,1.12,0),1.12,3.,px);NEAR=1.;FAR=12.;
        SWING=.15*osc(2.,0.)+.03*osc(1.,.3);INK=1.;              // fog, and nothing else in the world
    }else if(TAKE==4){                                           // wagon fire
        px=.092;C=level(vec3(-.1,1.33,0),.35,14.,px);NEAR=5.;FAR=30.;PEOPLE_PX=px;
        CASTN=2;INK=0.;POINT=true;L=vec3(.3,1.6,2.4);
        for(int i=0;i<2;i++){                                    // two of them, turn and turn about
            float b=fract(U*3.+.5*float(i)),up=ease(.0,.50,b)*(1.-ease(.62,.76,b)),late=ease(.12,.60,b)*(1.-ease(.70,.86,b));
            Pose a=still(0.);a.lean=.62-.74*up;a.look.y=-.15+.30*up;a.hip=vec3(.12-.20*up,-.09+.05*up,0);
            vec3 g=mix(vec3(.46,-.16,.0),vec3(-.02,.54,.0),up)+vec3(.18,.10,0)*sin(PI*up);
            a.hr=vec4(g+vec3(0,0,.06),0);a.hl=vec4(g-vec3(0,0,.06),0);a.elbow=.3;
            a.fr=vec3(-.30,.02*up,-.12);a.fl=vec3(.26,0,.12);a.toe=vec2(.5*(1.-up),0);a.lag=vec3(.10*(late-up),0,0);
            CAST[i]=stage(i==0?WHO_JONAH:WHO_ADA,a,i==0?vec3(-3.35,-.18,-.9):vec3(4.0,-.18,-.7),i==0?0.:PI);
            vec3 h=outof(CAST[i],handR(CAST[i]));float w=mix(-.55,2.45,up),v=mix(-.75,2.95,late),sx=i==0?1.:-1.;
            SA[i]=h;SB[i]=h+.95*vec3(sx*cos(v),sin(v),0);SM[i]=h+.55*vec3(sx*cos(w),sin(w),0);
        }
    }else if(TAKE==6){                                           // pass blocked
        px=.070;C=level(vec3(0,1.02,0),.35,12.,px);NEAR=5.;FAR=30.;PEOPLE_PX=bsPx=px;L=normalize(vec3(.62,.62,-.48));
        // the canyon wall it fell from, standing back in broken steps
        float cr=floor(uv.y*11.+.5);
        INK=step(-.13-.66*sat(uv.y+.02)+.05*hash(cr+3.),uv.x);
        CASTN=2;NS=2;
        for(int i=0;i<2;i++){                                    // dig, lever, throw it over the shoulder
            float b=fract(U*2.+.55*float(i)),dig=bump(.0,.20,.30,.48,b),heave=bump(.34,.56,.64,.95,b);
            Pose a=still(0.);a.hip=vec3(.16*dig-.10*heave,-.14*dig-.03,0);a.lean=.34+.50*dig-.42*heave;a.twist=-.5*heave;
            a.fr=vec3(-.32,0,-.12);a.fl=vec3(.30,0,.12);a.toe=vec2(.5*dig,0);a.look=vec3(0,-.30+.40*heave,0);
            vec3 g=mix(mix(vec3(.12,1.02,-.05),vec3(.26,.92,-.05),dig),vec3(.20,.86,-.10),heave);
            vec3 m=mix(mix(vec3(.52,.80,-.05),vec3(.68,.50,-.05),dig),vec3(.46,1.24,-.18),heave);
            a.hr=vec4(g,2);a.hl=vec4(m,2);a.elbow=.3;
            CAST[i]=stage(i==0?WHO_JONAH:WHO_EMMET,a,i==0?vec3(.45,0,-.5):vec3(2.15,0,.5),PI);
            vec3 A=outof(CAST[i],handR(CAST[i])),B=outof(CAST[i],handL(CAST[i])),d=normalize(B-A);
            SA[i]=A-d*.10;SB[i]=B+d*.62;
        }
        WAT=vec3(8.55,-.05,1.5);TEAM=1;TEAMACT=OX_STAND;
    }else if(TAKE==7){                                           // trail grave
        px=.043;C=lens(vec3(.35,1.75,-9.),vec3(.35,.47,.3),9.38*PIX/px);NEAR=3.;FAR=22.;REACH=7.;
        L=normalize(vec3(.22,.34,-.90));INK=1.;WGK=.50;wgPx=bsPx=px/WGK;
        TEAM=2;TEAMACT=OX_WALK;float go=13.4;
        WAT=vec3(2.55+go*(.5-U),-.42*.32,-.32);WD=go/WGK*U;WS=0.;
    }else if(TAKE==8){                                           // twister
        px=.330;C=level(vec3(10.3,4.35,0),.6,24.,px);NEAR=8.;FAR=60.;INK=1.;wgPx=bsPx=PEOPLE_PX=px;
        WD=TEAMRUN*U;WAT=vec3(.6,0,0);WS=.07*osc(5.,0.);WW=3.;
    }else if(TAKE==9){
        px=.042;C=level(vec3(0,.60,0),.9,8.,px);NEAR=4.;FAR=14.;PEOPLE_PX=px;                  // bad water
        float lift=bump(.12,.30,.58,.70,U),tip=bump(.50,.60,.72,.80,U),dip=bump(-.12,-.02,.03,.12,U)+bump(.88,.98,1.03,1.12,U);
        Pose a=poseKneel(0.);a.breath=osc(2.,0.);
        a.lean=.30-.12*lift+.22*dip;a.look=vec3(.12*tip*osc(4.,0.),-.45+.40*lift-.25*tip-.1*dip,0);
        a.hr=vec4(mix(vec3(.46,-.22-.20*dip,-.02),vec3(.44,.12,-.02),lift),0);a.hl=vec4(.24,-.36,.0,0);
        CASTN=2;CAST[0]=stage(WHO_NELL,a,vec3(1.0,0,0),PI);
        Pose b=still(TT);b.lean=.10+.12*lift-.06*tip;b.hip.x=.05*lift;b.look=vec3(0,-.25+.15*lift-.35*tip,0);b.wind=0.;
        b.hl=vec4(.10,-.36,.03,0);b.hr=vec4(.12,-.35,-.03,0);b.elbow=.3;b.breath=osc(2.,.2);
        CAST[1]=stage(WHO_IDA,b,vec3(1.98,0,.2),PI+.6);
        SA[0]=outof(CAST[0],handR(CAST[0]));SB[0]=vec3(tip,lift,dip);
        // white alkali and a black pool with nothing living at the edge of it
        INK=1.;float w=length((uv-vec2(-.62,-.22))/vec2(.80+.02*noise(uv.y*30.),.26))-1.;
        if(w<0.)INK=0.;
        for(int i=0;i<2;i++){                                    // what she pours back goes out in rings
            float g=fract(U-.665-.10*float(i)),r=.95*g;vec2 k=(uv-vec2(.02,-.135))*vec2(1.,3.4);
            float e=(length(k)-r)*max(length(k),1e-3)/max(length(k*vec2(1.,3.4)),1e-3);
            if(g<.55&&w<-.04&&abs(e)<PIX*mix(.75,.5,g*1.8))INK=1.;
        }
    }else if(TAKE==10){                                          // whiteout
        px=.112;C=level(vec3(-1.6,1.55,0),.8,18.,px);NEAR=5.;FAR=40.;PEOPLE_PX=wgPx=bsPx=px;
        WD=4.96*U;WAT=vec3(2.4,0,0);WS=.04*osc(2.,0.);TEAM=2;TEAMACT=OX_STRAIN;
        Pose a=poseHaul(4.*U);a.blink=0.;a.lean=.66+.05*osc(8.,0.);a.look=vec3(0,-.25,0);a.wind=1.;a.breath=0.;
        a.hl=vec4(.20,-.10,.06,0);a.hr=vec4(.14,-.02,-.08,0);a.lag=vec3(-.16+.05*osc(5.,0.),0,0);
        CASTN=1;CAST[0]=stage(WHO_JONAH,a,vec3(-7.0,0,-.6),PI);SA[0]=outof(CAST[0],handR(CAST[0]));
        INK=1.;
    }else if(TAKE==5){                                           // wild berries
        px=.072;LAY=1;C=level(vec3(0,.0,0),.0,30.,px);NEAR=20.;FAR=40.;EPS=.005;
        float up=glide(.10,.31,U)*(1.-glide(.62,.90,U)),pluck=bump(.03,.08,.09,.14,U),chew=bump(.38,.42,.76,.82,U)*osc(9.,0.),low=bump(.335,.40,.60,.74,U),lean=bump(.20,.30,.36,.46,U);
        FA=face();FA.wind=-.01;FA.breath=.5+.5*osc(2.,0.);
        GAPE=.30+.70*bump(.22,.29,.335,.37,U)-.18*bump(.36,.40,.78,.84,U)+.18*max(chew,0.);JOY=step(.372,U)*step(U,.60);
        FA.pitch=-.03+.10*bump(.34,.42,.56,.66,U)+.02*chew;FA.yaw=.06*bump(.62,.68,.86,.92,U);FA.roll=.07*bump(.36,.44,.58,.68,U);
        FA.gaze=vec2(mix(-.30,-.12,up),mix(-.12,-.22,up)+.25*bump(.60,.66,.84,.90,U));FA.lid=JOY>.5?1.:blink(U*SEC,4.9);
        FA.brow=.45+.4*bump(.62,.68,.86,.92,U);
        FAT=vec3(2.98-.14*lean,.06-.03*lean,0);FATURN=1.05;L=normalize(vec3(-.55,.30,-.75));
        HELD=vec3(mix(vec2(.034,.006),vec2(.548,-.128),up)+vec2(-.05,.05)*sin(PI*up)+vec2(.030,-.012)*pluck+vec2(-.20,-.40)*low,0);
        REACHA=-2.35*up;CURL=ease(.35,.80,up);                    // the wrist drops, the other fingers fold away, and only two come to her mouth
        INK=0.;
    }else if(TAKE==11){
        px=.078;LAY=1;C=level(vec3(0,.0,0),.0,30.,px);NEAR=18.;FAR=46.;EPS=.005;                 // empty pantry
        float th=.262-uv.y,te=abs(uv.x+.665-.05*th)-th*(.46+.62*th+(uv.x<-.66?.10:0.))-.006*osc(1.,0.)*sat(th*2.);
        INK=te<0.&&uv.y>-.235?1.:0.;                             // a tent with one lamp in it, and people sat in the warm of it
        WGK=.34;WAT=vec3(-.95,-3.1,2.);PEOPLE_PX=px*WGK;
        Pose b=poseSit(TT,.1);b.lean=.45;b.look=vec3(0,-.5,0);
        CAST[1]=stage(WHO_NELL,b,vec3(.34,0,.1),0.);
        b.lean=.50;b.look.y=-.65;CAST[2]=stage(WHO_JONAH,b,vec3(-.52,0,.1),0.);
    }
}
// Where a point of Ida's head is in the set.
vec3 idaAt(vec3 p){
    p-=vec3(-.22,-.85,0);p.yz=rot(-FA.roll)*p.yz;p.xy=rot(-FA.pitch)*p.xy;p.xz=rot(-FA.yaw)*p.xz;p+=vec3(-.22,-.85,0);
    float c=cos(FATURN),s=sin(FATURN);return FAT+vec3(-c*p.x+s*p.z,p.y,-s*p.x-c*p.z);
}
// What the ray found: v is where, n the normal, sh 1 in the light.
void paint(vec2 uv,vec3 v,vec3 n,vec3 rd,vec3 l,float t,float sh){
    float px=footprint(t);
    DEPTH=t;ID=M==GROUND?1.:2.;INK=0.;
    if(LAY==1){
        if(TAKE==11&&(M==TIN||M>=10&&M<20)){
            INK=M==TIN?1.:v.z>3.?0.:paintPerson(n,rd,l,sh,px*WGK,.0);ID=float(M);return;
        }
        INK=paintFace(n,rd,l,sh*1.,px,.03);
        if(TAKE==5){
            RIM=M==FHAIR?0.:-.8;ID=2.;
            // Her face is one clean white shape, and what is on it is drawn here in OLED pixels,
            // from a point between her eyes that goes where her head goes.
            vec3 h=fcHead(faceTurn(v-FAT,FATURN),FA,vec3(-.22,-.85,0));
            bool front=(M==FSOFT||M==FINK||M==FEYE)&&h.x>.30&&h.y>-.70-.2*h.x+.25*abs(h.z);
            if(front){
                INK=1.;SPECK=0.;
                vec2 e=panel(uv)-floor(panel(toScreen(C,idaAt(vec3(.86,.0,0))).xy))-.5;
                for(int i=0;i<2;i++){
                    vec2 o=e-(i==0?vec2(-4.,0.):vec2(4.5,0.));o.x*=i==0?-1.:1.;       // o.x runs outwards
                    if(JOY<.5){
                        if(FA.lid>.55){if(abs(o.x)<2.6&&abs(o.y+.6-.16*o.x*o.x)<.55)INK=0.;}
                        else{
                            vec2 g=floor(vec2(FA.gaze.x*(i==0?-1.:1.),FA.gaze.y)*4.+.5);
                            if(length((o-g*vec2(.5,.5))/vec2(i==0?1.55:2.05,2.1))<1.)INK=0.;
                            if(o.x>-2.1&&o.x<(i==0?2.:3.1)&&abs(o.y-2.+.13*o.x*o.x)<.55)INK=0.;
                            if(sdBox(e-(i==0?vec2(-4.,0.):vec2(4.5,0.))-g*.5-vec2(-.5,.5),vec2(.5))<0.){INK=1.;SPECK=1.;}
                        }
                    }
                    if(abs(o.x-.4)<2.2&&abs(o.y-5.2-1.6*FA.brow+.10*(o.x-.4)*(o.x-.4))<.5)INK=0.;
                }
                if(sdBox(e-vec2(-1.5,-3.),vec2(1.,.5))<0.)INK=0.;
            }
            if(front){
                vec2 k=vec2(h.z,h.y+.47);float w=k.x/.27,c=1.-w*w;
                if(length(k*vec2(.8,1.))<.27)INK=1.;
                if(abs(w)<1.){
                    float lo=.13-mix(.17,.36,GAPE)*c,hi=.13-mix(.17,.10,GAPE)*c;      // the smile, and how far it is open
                    if(k.y>lo-.040&&k.y<hi+.040)INK=0.;
                }
                if(length((k-vec2(.425,.005))*vec2(1.,.8))<.078){INK=0.;SPECK=1.;}   // juice at the corner of it
                if(JOY>.5){                                      // eyes shut because it is so good
                    vec2 e=vec2((abs(h.z)-.36)/.25,h.y);
                    if(abs(e.x)<1.&&abs(e.y-.05+.15*e.x*e.x)<.048)INK=0.;
                }
            }
        }
        return;
    }
    if(TAKE==1){
        INK=M<10?paintWagon(n,rd,l,sh,px,.05):M>=10&&M<20?paintPerson(n,rd,l,sh,px,.0):0.;
        RIM=M==HULK||M==GROUND?0.:-.8;ID=M<10?3.:M==HULK?4.:ID;return;
    }
    if(TAKE==2){INK=0.;return;}
    if(TAKE==7){                                                 // black on the white hill, and white when the shade goes over
        INK=M==CROSS?1.-sh:M>=ROCK?max(1.-sh,step(.62,dot(n,normalize(vec3(.5,.7,-.5))))):sh;ID=M==GROUND?1.:float(M);RIM=M>=ROCK?-.8:0.;
        return;
    }
    if(TAKE==3){INK=0.;return;}
    if(TAKE==4){
        if(M==GROUND){INK=step(abs(v.x-.2)-.8*noise(v.xz*vec2(.3,2.)),6.6+.35*flicker(clockT(),2.)-.2*max(-v.z,0.));return;}
        return;
    }
    if(TAKE==6){                                                // flat broken faces, each one wholly lit or wholly not
        if(M>=ROCK){INK=step(.50,dot(n,normalize(vec3(.50,.80,-.22))));ID=float(M);RIM=-.8;}
        return;
    }
    if(TAKE==8||TAKE==9){INK=0.;return;}
    INK=M==GROUND?1.:0.;
}
float leaf(vec2 p,vec2 at,float a,float len,float wid){       // pointed at both ends, below zero inside
    p=rot(-a)*(p-at);float x=p.x/len;if(x<0.||x>1.)return max(length(vec2(p.x-clamp(p.x,0.,len),p.y)),1e-3);
    return abs(p.y)-wid*sin(PI*pow(x,.75));
}
// A dark berry: a burning edge and the sun on its shoulder. o in OLED pixels.
void berry(vec2 o,float r){
    float d=length(o);if(d<r+1.05){INK=0.;RIM=0.;}
    if(abs(d-r+.55)<.60||sdBox(o-vec2(-1.45,1.45),vec2(.95))<0.){INK=1.;SPECK=1.;}
}
// A bramble hanging in from the left with the sun on it, and a small bird along to see fair play.
void bush(vec2 uv){
    float sag=.012*bump(.03,.08,.10,.24,U)*(1.+2.*sin(U*90.)*step(.1,U));
    float x=uv.x,y=-.015-.10*sat(x+.75)*sat(x+.75)*2.-sag*sat(x+.8)*2.;
    if(x<-.02&&abs(uv.y-y)<.018-.010*sat(x+.9))INK=1.;
    const vec3 S[2]=vec3[2](vec3(-1.02,-.70,.27),vec3(-.96,.80,.26));
    for(int i=0;i<2;i++){
        vec2 at=vec2(S[i].x,-.015-.10*sat(S[i].x+.75)*sat(S[i].x+.75)*2.-sag*sat(S[i].x+.8)*2.);
        float a=S[i].y+.05*osc(1.,float(i)*.37),d=leaf(uv,at,a,S[i].z,S[i].z*.27);
        if(d<.014)INK=0.;
        if(d<0.){vec2 q=rot(-a)*(uv-at);INK=abs(q.y)<.0085&&q.x>.03&&q.x<S[i].z*.8?0.:1.;}
    }
    vec2 g=(floor(vec2(-.115,-.045-sag*1.6)/PIX)+.5)*PIX;        // the bunch, at the very end of the bough
    const vec2 G[7]=vec2[7](vec2(-8.,4.),vec2(0.,6.),vec2(-4.,-3.),vec2(9.,3.),vec2(5.,-4.),vec2(-9.,-9.),vec2(0.,-11.));
    for(int i=0;i<6;i++){                                        // each on its own stalk
        vec2 a=vec2(-11.5,3.2),b=G[i],o=(uv-g)/PIX;
        if(sdBez(vec3(o,0),vec3(a,0),vec3(mix(a.x,b.x,.45),max(a.y,b.y)+1.5,0),vec3(b,0),.62,.5)<0.)INK=1.;
    }
    for(int i=0;i<7;i++){
        float back=i==3?ease(.44,.60,U)+step(U,.3):1.;           // another swings round into the gap she left
        if(i==3&&U>.085&&U<.44)continue;
        berry((uv-g)/PIX-G[i]*back,4.4);
    }
    // the bird. It moves the way they do: quite still, then somewhere else.
    float turn=step(.13,U)*step(U,.47),peer=ease(.60,.63,U)*(1.-ease(.90,.93,U)),dip=bump(.30,.32,.35,.37,U);
    float cock=.60*bump(.500,.520,.570,.590,U)-.50*bump(.700,.720,.800,.820,U)+.45*bump(.030,.050,.090,.110,U);   // it puts its head on one side to think about her
    vec2 q=(uv-vec2(-.55,-.012-sag*.4))/1.32;q.y-=.006*step(.5,fract(U*6.))*(1.-peer);
    float face=turn>.5?-1.:1.;
    vec2 k=vec2(q.x*face,q.y),h=vec2(.058+.030*peer+.02*dip,.128-.010*peer-.035*dip);
    float bd=smin(sdLimb(k,vec2(-.035,.045),vec2(.025,.070),.034,.050),length(k-h)-.044,.03);
    float tl=sdLimb(k,vec2(-.04,.045),vec2(-.155,.010+.02*step(.5,fract(U*4.))),.026,.013);
    vec2 bk=rot(.20*peer+.8*dip-cock)*(k-h);float beak=max(abs(bk.y+.004)-.016*sat(1.-(bk.x-.035)/.050),.03-bk.x);
    float all=min(min(bd,tl),beak);
    if(abs(k.x+.002)<.034&&abs(abs(k.x+.002)-.020)<.0085&&k.y<.03&&k.y>-.02)INK=1.;
    if(all<.010)INK=0.;
    if(all<0.){
        INK=1.;
        if(sdLimb(k,vec2(-.085,.030),vec2(.004,.066),.004,.020)<0.)INK=0.;   // a folded wing
        if(length(rot(-cock*1.4)*(k-h)-vec2(.014,.008))<.0115){INK=0.;SPECK=1.;}
    }
}
// One tuft, rooted at at: blades that bend from halfway up. Below zero inside.
float tuft(vec2 uv,vec2 at,float h,int n,float wide,float seed){
    vec2 p=uv-at;float d=1.;if(abs(p.x)>wide+h||p.y>h*1.1||p.y<-.03)return d;
    for(int i=0;i<n;i++){
        vec2 r=hash2(vec2(float(i),seed));float s=(float(i)+.5)/float(n)*2.-1.,top=h*(1.-.45*s*s)*(.65+.45*r.x),v=sat(p.y/top);
        float x=wide*s+(s*.55+.30+.22*osc(1.,r.y*.25+at.x*.4)+.10*osc(2.,r.x+at.x))*top*v*v;
        d=min(d,abs(p.x-x)-PIX*(.95-.62*v)+step(top,p.y));
    }
    return d;
}
// A steer's skull, nose down. One unit from the poll to the muzzle.
void steer(vec2 p){
    float x=abs(p.x),d=1e3,h;
    d=sdLimb(vec3(x,p.y,0),vec3(.0,.02,0),vec3(.0,-.30,0),.27,.22);
    d=smin(d,sdLimb(vec3(x,p.y,0),vec3(.0,-.30,0),vec3(.0,-.84,0),.17,.125),.10);
    d=smin(d,length(vec2(x-.24,p.y+.10))-.10,.06);
    h=sdBez(vec3(x,p.y,0),vec3(.14,.12,0),vec3(.92,.02,0),vec3(1.02,.50,0),.115,.020);
    d=min(d,h);
    if(d<.055)INK=0.;
    if(d<0.)INK=1.;
    if(length((vec2(x-.205,p.y+.13))*vec2(1.,.82))<.095)INK=0.;             // sockets
    if(p.y<-.70&&p.y>-.93&&abs(x-.055)<.034)INK=0.;                       // and where it breathed
}
// The sickroom. Somebody lies propped on a pillow with a wet cloth on the brow, somebody
// sits by the bed, one candle between them. Nobody in particular: it may be any of the five.
// Heads are drawn upright, looking right, in OLED pixels from the ear, then laid down.
bool sickFace(vec2 p,float part){                               // part: the lips come open
    vec2 P[22]=vec2[22](vec2(7.,16.),vec2(12.6,14.),vec2(14.0,8.6),vec2(13.8,4.6),vec2(12.3,2.4),vec2(13.4,-.8),vec2(18.4,-4.0),vec2(17.8,-7.2),vec2(13.4,-7.2),
        vec2(15.2,-9.6),vec2(14.6,-11.2),vec2(10.4,-11.8-.5*part),vec2(14.4,-12.6-part),vec2(14.6,-14.8-part),vec2(14.8,-18.4-part),vec2(12.2,-21.6-part),
        vec2(5.,-21.2-.6*part),vec2(-1.5,-18.),vec2(-4.6,-11.),vec2(-4.,-3.),vec2(-1.6,4.),vec2(3.5,13.));
    RING(P,22,p)
}
bool sickNeck(vec2 p){
    const vec2 P[6]=vec2[6](vec2(7.,-17.),vec2(5.5,-26.),vec2(8.,-36.),vec2(-12.,-34.),vec2(-8.,-20.),vec2(-5.,-9.));
    RING(P,6,p)
}
bool sickHair(vec2 p){
    const vec2 P[11]=vec2[11](vec2(9.,16.),vec2(2.,19.),vec2(-9.,16.),vec2(-15.,6.),vec2(-14.,-4.),vec2(-11.,-12.),vec2(-5.,-14.),vec2(0.,-8.),vec2(2.,-2.),vec2(8.,5.),vec2(13.,10.));
    RING(P,11,p)
}
bool sickCloth(vec2 p){                                          // folded, and hanging a little over the temple
    const vec2 P[10]=vec2[10](vec2(12.0,18.0),vec2(16.0,16.8),vec2(17.0,12.0),vec2(16.2,8.2),vec2(12.0,7.6),vec2(5.,6.8),vec2(-4.0,3.0),vec2(-7.6,4.0),vec2(-7.0,10.8),vec2(3.,16.0));
    RING(P,10,p)
}
bool nurseFace(vec2 p){
    const vec2 P[18]=vec2[18](vec2(6.,12.),vec2(11.6,10.4),vec2(12.6,5.6),vec2(10.4,2.2),vec2(11.4,.2),vec2(17.6,-3.4),vec2(16.4,-5.6),vec2(11.8,-5.2),
        vec2(14.8,-7.6),vec2(11.2,-8.6),vec2(14.2,-10.),vec2(11.0,-11.2),vec2(13.8,-13.0),vec2(10.8,-16.2),vec2(5.,-13.6),vec2(1.4,-7.),vec2(2.4,1.),vec2(4.4,8.));
    RING(P,18,p)
}
bool nurseBonnet(vec2 p){
    const vec2 P[11]=vec2[11](vec2(8.6,16.4),vec2(1.,18.),vec2(-11.,14.),vec2(-16.,3.),vec2(-13.,-8.),vec2(-10.,-14.),vec2(-3.,-14.5),vec2(-1.6,-11.),vec2(-2.4,-3.),vec2(-.4,6.),vec2(3.6,13.));
    RING(P,11,p)
}
void sickroom(vec2 o){
    float br=.5-.5*cos(TAU*2.*U);br=br*br*(3.-2.*br);            // in, a rest, out, a rest
    float stir=bump(.42,.52,.70,.86,U);                          // a bad dream goes over the face
    // the candle
    vec2 c=o-vec2(59.,0);float lick=flicker(clockT(),3.),fx=.5*osc(5.,0.)+.4*osc(3.,.3)-.8*stir;
    if(abs(c.x)<2.&&c.y<21.)lay(1.,1.,9.,0.);
    if(sdBez(vec3(c,0),vec3(0,24.2,0),vec3(-.3*fx,26.6,0),vec3(fx*1.2,28.8+2.4*lick,0),2.1,.25)<0.)lay(1.,1.,9.,0.);
    // whoever is sitting up tonight
    vec2 q=o-vec2(92.-2.5*stir,19.8-.8*stir-.4*br);q.x=-q.x;q=rot(-.16-.08*stir)*q/.77;
    if(nurseBonnet(q))lay(1.,2.,8.,0.);
    if(nurseFace(q)){
        lay(1.,3.,8.,0.);
        if(brush(q,vec2(5.4,.9),vec2(7.6,-1.8),vec2(10.4,-.9),1.2)<0.)INK=0.;
    }
    // the pillow
    float pt=20.6-.13*max(o.x-6.,0.)-.03*(o.x-6.)*(o.x-6.)*step(o.x,6.)-.005*max(o.x-6.,0.)*max(o.x-6.,0.);
    if(o.y<pt&&o.x<44.){
        lay(1.,4.,7.,0.);
        if(brush(o,vec2(1.,5.),vec2(4.,8.),vec2(10.,9.),1.1)<0.)INK=0.;
    }
    // the one who is ill
    q=rot(1.41-.09*stir)*(o-vec2(25.,13.2))/.88;
    if(sickHair(q))lay(0.,5.,6.,0.);
    if(sickNeck(q))lay(1.,5.,6.,0.);
    if(sickFace(q,1.2*stir+.35*br)){
        lay(1.,6.,5.,0.);
        if(brush(q,vec2(4.2,.4),vec2(6.8,-2.8),vec2(10.2,-1.4),1.15)<0.)INK=0.;
    }
    if(brush(q,vec2(13.6,-22.4),vec2(3.,-23.2),vec2(-4.,-13.),1.5)<0.)INK=0.;   // the shade under the jaw
    if(sickCloth(q))lay(1.,7.,4.,-.9);
    // the blanket, and the breath under it
    float x=o.x,up=8.+7.6*ease(42.,58.,x)-7.*ease(63.,85.,x)+5.*ease(100.,117.,x)-3.*ease(121.,134.,x)+2.2*br*bump(44.,58.,64.,84.,x);
    if(x>43.+.35*(9.-o.y)&&o.y<up){
        lay(1.,8.,3.,-.9);vec2 b=vec2(x,up-o.y);
        if(brush(b,vec2(74.,2.),vec2(72.,9.),vec2(60.,14.),1.2)<0.)INK=0.;
        if(brush(b,vec2(88.,1.5),vec2(91.,7.),vec2(104.,10.),1.2)<0.)INK=0.;
        if(brush(b,vec2(116.,2.5),vec2(113.,7.),vec2(120.,12.),1.1)<0.)INK=0.;
    }
}
// Out in the dark: a mother with her shawl over her head, and in front of her a child
// holding up a bowl to the lit tent. It is tipped so we see to the bottom of it, and there
// is nothing there. The light is the tent's, on one side of each of them. Heads are drawn
// upright, looking right, in OLED pixels from the ear, and then turned to face it.
bool motherFace(vec2 p){                                         // the light stops at a cheek with nothing under it
    const vec2 P[19]=vec2[19](vec2(5.,13.),vec2(10.8,11.8),vec2(12.6,7.4),vec2(11.2,3.4),vec2(11.4,1.2),vec2(16.8,-3.2),vec2(16.0,-5.4),vec2(12.0,-5.4),vec2(14.0,-8.2),
        vec2(9.8,-10.0),vec2(13.6,-11.8),vec2(12.8,-15.0),vec2(10.2,-17.8),vec2(6.2,-16.4),vec2(6.4,-11.6),vec2(5.6,-8.4),vec2(1.2,-5.2),vec2(.8,1.),vec2(3.,8.));
    RING(P,19,p)
}
bool motherShawl(vec2 p){
    const vec2 P[17]=vec2[17](vec2(10.2,17.),vec2(4.,20.6),vec2(-6.,20.4),vec2(-15.,14.),vec2(-19.,3.),vec2(-22.,-9.),vec2(-34.,-18.),vec2(-46.,-34.),vec2(-20.,-44.),vec2(16.,-40.),
        vec2(12.,-26.),vec2(5.,-21.),vec2(-1.,-17.),vec2(-3.4,-9.),vec2(-3.2,0.),vec2(-.6,8.),vec2(4.6,14.));
    RING(P,17,p)
}
bool childFace(vec2 p){
    const vec2 P[16]=vec2[16](vec2(2.,8.4),vec2(6.8,7.8),vec2(9.0,4.2),vec2(7.6,.8),vec2(8.2,-.8),vec2(11.8,-2.6),vec2(10.8,-4.4),vec2(8.0,-4.2),vec2(10.4,-6.2),vec2(8.0,-7.4),vec2(9.8,-9.0),vec2(8.2,-11.4),vec2(4.0,-11.0),vec2(.2,-7.8),vec2(-1.4,-2.),vec2(-.6,4.));
    RING(P,16,p)
}
bool childCap(vec2 p){
    const vec2 P[9]=vec2[9](vec2(8.4,9.6),vec2(3.,12.4),vec2(-4.,11.4),vec2(-9.4,6.),vec2(-10.,-2.),vec2(-8.0,-9.6),vec2(-3.4,-8.6),vec2(-3.2,-1.),vec2(1.,8.6));
    RING(P,9,p)
}
void hungry(vec2 o){
    float br=.5*osc(2.,0.),lift=bump(.30,.44,.66,.84,U),bow=bump(.40,.52,.74,.92,U);     // up with it, a little higher. She looks down
    // the mother
    vec2 c=vec2(111.-1.2*bow,18.4-1.0*bow+.35*br),q=o-c;float a=.10+.09*bow;q.x=-q.x;q=rot(a)*q/.80;
    if(motherShawl(q)){
        lay(1.,2.,8.,0.);
        if(brush(q,vec2(-3.,18.),vec2(-12.,6.),vec2(-9.,-14.),1.2)<0.)INK=0.;
        if(brush(q,vec2(-9.,-16.),vec2(-18.,-20.),vec2(-24.,-34.),1.3)<0.)INK=0.;
    }
    if(motherFace(q)){
        lay(1.,3.,8.,0.);
        vec2 y=rot(-a)*vec2(6.0,-.6)*.80;y=o-floor(c+vec2(-y.x,y.y))-.5;                 // the lid is down, in whole pixels
        if(abs(y.x)<2.6&&abs(y.y+.35-.20*y.x*y.x)<.72)INK=0.;
    }
    // the child, against her
    float d=min(sdLimb(o,vec2(86.,3.+.3*br),vec2(87.,-6.),4.6,8.),1e3);
    if(d<1.1)lay(0.,4.,6.,0.);if(d<0.)lay(1.,5.,6.,0.);
    c=vec2(83.,18.8+.4*lift+.25*br);a=-.02-.14*lift;q=o-c;q.x=-q.x;q=rot(a)*q;
    bool cap=childCap(q),face=childFace(q);
    if(!cap&&!face){vec2 g=(q-vec2(-.5,.5))/vec2(10.8,11.6);if(length(g)<1.&&q.y>-8.)lay(0.,4.,5.5,0.);}
    if(cap)lay(1.,6.,5.,0.);
    if(face){lay(1.,7.,5.,0.);vec2 y=rot(-a)*vec2(5.2,.6);y=floor(c+vec2(-y.x,y.y)+.5);         // a dark eye, whole pixels, and it blinks
        float shut=step(.5,blink(U*SEC,1.1)+blink(U*SEC,4.6));if(sdBox(o-y-vec2(.5*shut,-.5),vec2(1.+.5*shut,1.5-shut))<0.){INK=0.;SPECK=1.;}}
    // the bowl, and the two hands that have it
    vec2 h=vec2(57.5,9.6+2.4*lift+.25*br),e=rot(-.16)*(o-h);
    d=min(sdLimb(o,vec2(84.,2.5),vec2(74.,1.2+1.4*lift),3.0,2.3),sdLimb(o,vec2(74.,1.2+1.4*lift),h+vec2(8.2,-3.0),2.3,1.7));
    if(d<1.)lay(0.,4.,4.,0.);if(d<0.)lay(1.,8.,4.,0.);
    float rim=length(e/vec2(8.6,3.0))-1.,cup=max(length(e/vec2(8.6,8.0))-1.,e.y);
    if(min(rim,cup)<.14)lay(0.,4.,3.,0.);
    if(min(rim,cup)<0.)lay(1.,9.,3.,0.);
    if(length(e/vec2(6.9,1.75))<1.)INK=0.;
}
// One finger laid over what is there: a black edge, then the light.
void digit(vec2 o,vec2 a,vec2 b,vec2 c,float ra,float rb){
    float d=min(sdLimb(o,a,b,ra,mix(ra,rb,.5)),sdLimb(o,b,c,mix(ra,rb,.5),rb));
    if(d<.95){INK=0.;RIM=0.;}if(d<0.)INK=1.;
}
// Ida's hand taking one. o in OLED pixels from what is between finger and thumb, wrist to the right.
void pinch(vec2 o,vec2 elbow){
    float d=sdLimb(o,vec2(22.,-3.5),elbow,3.0,4.6);if(d<1.){INK=0.;RIM=0.;}if(d<0.)INK=1.;
    if(CURL<.99){
        const vec2 K=vec2(17.,2.);float c=CURL*.92;
        digit(o,mix(vec2(19.,3.),K,c),mix(vec2(19.5,8.8),K,c),mix(vec2(16.6,11.6),K,c),1.55,1.15);
        digit(o,mix(vec2(16.2,4.),K,c),mix(vec2(14.6,10.0),K,c),mix(vec2(10.4,11.8),K,c),1.7,1.25);
        digit(o,mix(vec2(14.,4.),K,c),mix(vec2(10.2,8.6),K,c),mix(vec2(5.2,8.8),K,c),1.75,1.3);
    }
    d=min(sdLimb(o,vec2(15.8,.4),vec2(22.5,-3.2),4.6,3.1),length(o-vec2(17.,2.))-3.6);if(d<0.)INK=1.;
    digit(o,vec2(13.5,2.6),vec2(7.4,6.4),vec2(1.2,4.3),1.9,1.35);
    d=min(sdLimb(o,vec2(14.,-2.6),vec2(7.,-4.9),2.2,1.7),sdLimb(o,vec2(7.,-4.9),vec2(1.4,-3.9),1.7,1.4));
    if(d<.95&&o.x<12.)INK=0.;if(d<0.)INK=1.;
}
void picking(vec2 uv){
    vec2 at=HELD.xy;float a=REACHA;
    pinch(rot(a)*(uv-at)/PIX/.88,rot(a)*(vec2(.62,-.50)-at)/PIX/.88);
    if(U>.085&&U<.34)berry((uv-at)/PIX,3.6);
}
// Emmet in his cap with the lantern at the end of his arm. o in OLED pixels from between
// his boots, he looks left. up 0..1 is how high he can get it.
void lad(vec2 o,float up){
    float br=.25*osc(2.,0.),toe=1.3*up,sw=.20*osc(2.,.18)+.06*osc(3.,.4);
    vec2 hip=vec2(.5-.5*up,8.8+toe*.7),ch=hip+vec2(-.7-.5*up,5.0+br*.5),hd=ch+vec2(-.9-.3*up,5.0+.3*up);
    float d=sdLimb(o,hip,ch,2.15,2.55);
    d=min(d,sdLimb(o,hip+vec2(-.7,0),vec2(-2.7,4.6+.6*toe),1.75,1.25));d=min(d,sdLimb(o,vec2(-2.7,4.6+.6*toe),vec2(-2.5,1.2+.5*toe),1.25,1.05));
    d=min(d,sdLimb(o,hip+vec2(.7,0),vec2(2.5,4.4+.7*toe),1.75,1.25));d=min(d,sdLimb(o,vec2(2.5,4.4+.7*toe),vec2(3.3,1.2+toe),1.25,1.05));
    d=min(d,sdLimb(o,vec2(-2.4,.9+.5*toe),vec2(-4.7,.75),1.05,.85));     // boots he has not grown into
    d=min(d,sdLimb(o,vec2(3.5,.9+toe),vec2(1.3,.75),1.05,.85));
    d=min(d,sdLimb(o,ch+vec2(1.3,.6),ch+vec2(3.4,-2.4),1.15,.95));d=min(d,sdLimb(o,ch+vec2(3.4,-2.4),ch+vec2(2.2,-5.0),.95,.95));
    d=min(d,length(o-ch-vec2(-.5,2.6))-1.2);
    d=min(d,length((o-hd)*vec2(1.06,.95))-2.55);                          // the head, a nose, hair out from under
    d=min(d,length(o-hd-vec2(-2.5,-.5))-.75);
    d=min(d,length(o-hd-vec2(2.3,-1.4))-.95);
    vec2 c=rot(-.10+.12*up)*(o-hd-vec2(.3,2.2));
    d=min(d,max(length(c*vec2(.72,1.15))-2.75,-c.y-.4));                  // the cap, with a peak you could stand on
    d=min(d,sdLimb(c,vec2(-2.4,.0),vec2(-6.3,-.45),.80,.66));
    vec2 sh=ch+vec2(-.6,1.0),hn=sh+mix(vec2(-7.8,.9),vec2(-9.7,3.6),up),el=mix(sh,hn,.5)+vec2(0,-1.3+.9*up);
    d=min(d,min(sdLimb(o,sh,el,1.25,1.05),sdLimb(o,el,hn,1.05,.95)));
    if(d<0.)INK=0.;
    vec2 l=rot(-sw)*(o-hn-vec2(-.4,0));l.y+=6.6;                          // l from the middle of the glass
    float k=min(sdBox(l-vec2(0,-3.1),vec2(2.7,.65)),sdBox(l-vec2(0,2.7),vec2(2.0,.55)));
    k=min(k,sdBox(l,vec2(2.5,2.9)));k=min(k,abs(length((l-vec2(0,4.3))*vec2(1.,.9))-1.6)-.45);
    if(k<0.){INK=length(l*vec2(1.25,1.))<1.75?1.:0.;SPECK=1.;}
}
// What he is looking for. o in OLED pixels from under its belly, facing left.
float stray(vec2 o){
    float tail=.8*osc(2.,.1),hd=.6*bump(.05,.12,.24,.30,U);
    float d=sdLimb(o,vec2(-4.2,6.6),vec2(4.6,6.5),2.5,2.3);
    d=min(d,sdLimb(o,vec2(-4.4,7.6),vec2(-7.4,9.0+hd),1.9,1.3));
    d=min(d,sdLimb(o,vec2(-7.4,9.2+hd),vec2(-9.6,8.0+hd),1.4,.9));
    d=min(d,sdBez(vec3(o,0),vec3(-7.2,10.2+hd,0),vec3(-10.2,10.6+hd,0),vec3(-9.8,13.2+hd,0),.62,.45));
    d=min(d,sdBez(vec3(o,0),vec3(-6.8,10.2+hd,0),vec3(-4.2,10.8+hd,0),vec3(-4.6,13.2+hd,0),.62,.45));
    for(int i=0;i<4;i++){float x=i<2?-5.2+1.9*float(i):2.9+2.1*float(i-2);d=min(d,sdLimb(o,vec2(x*.95,5.),vec2(x,.3),1.0,.62));}
    return min(d,sdLimb(o,vec2(6.6,7.4),vec2(7.7+tail,2.6),.55,.7));
}
// White on white: the yoke he was in, what is left of his going, and the boy.
void strayed(vec2 uv){
    float gone=bump(.30,.50,.62,.84,U);
    vec2 at=vec2(-.76,.010),o=(uv-at)/PIX/.92;
    // fog comes up between them in long low banks, from the ground first
    float f=noise(vec2(uv.x*5.2+2.,uv.y*17.)+orb(.45))*.8+.5*sat((uv.y-at.y)*4.6)+.10*osc(1.,.2);
    if(stray(o)<0.&&f>mix(.24,1.18,gone))INK=0.;
    for(int i=0;i<15;i++){                                       // two by two, each a little further off
        float s=float(i)/14.,k=1./(1.+4.6*s),far=(1.-k)/.821;    // k is the size it has shrunk to
        vec2 c=vec2(mix(.78,-.62,pow(s,.80))+.05*sin(s*7.),mix(-.215,.000,far));
        c.y+=(float(i&1)-.5)*.080*k;
        vec2 q=(uv-c)/PIX/max(k,.36)/1.4;q=rot(.12)*q;
        float d=min(sdLimb(q,vec2(-2.6,1.0),vec2(1.6,1.35),.55,1.25),sdLimb(q,vec2(-2.6,-1.0),vec2(1.6,-1.35),.55,1.25));
        if(d<0.){INK=0.;SPECK=1.;}
    }
    lad((uv-vec2(-.16,-.205))/PIX,gone);
}
// The tornado: a rope of black cloud let down from a level deck, wide where it leaves it,
// bent once like an S, thin where it touches. White sky on both sides all the way up. Only
// the foot wanders. o in OLED pixels, the ground is at 2.4 and the deck at 28.
float twSpine(float s){
    float foot=92.+3.5*osc(1.,0.),k=sat(s);
    return mix(foot,97.,ease(k))+3.6*sin(TAU*(.98*k-.02+.07*osc(1.,.3)*(1.-k)))*smoothstep(0.,.25,k)*(1.-.75*smoothstep(.7,1.,k));
}
float twGirth(float s){return 1.5+1.5*s+2.2*s*s*s+12.*pow(smoothstep(.66,1.05,s),2.);}
void twister(vec2 o){
    float s=(o.y-2.4)/25.6;
    float deck=28.4+.9*sin(o.x*.11-TAU*U)+.35*sin(o.x*.23+2.+TAU*U);
    if(o.y>deck)lay(0.,0.,1.,0.);
    if(s>-.1&&s<1.2){
        float w=twGirth(s),x=o.x-twSpine(s);
        w+=.45*sin(TAU*(1.7*s-4.*U)+(x<0.?0.:2.2))*smoothstep(.1,.35,s)*(1.-smoothstep(.75,.95,s));   // it turns: a swelling runs down each side
        if(abs(x)<w)lay(0.,0.,1.,0.);
    }
    // the ground going up at its foot, one low puff of it, rolling
    float d=1e3,fx=twSpine(.05);
    const vec3 B[6]=vec3[6](vec3(-10.4,1.8,2.7),vec3(-6.2,4.2,3.6),vec3(-1.2,3.2,3.8),vec3(4.4,4.6,3.5),vec3(9.0,2.6,3.0),vec3(13.2,1.4,1.9));
    for(int i=0;i<6;i++){
        float an=TAU*(2.*U+float(i)*.31);
        d=smin(d,length(o-vec2(fx,0)-B[i].xy-vec2(.9*cos(an),.8*sin(an)))-B[i].z-.35*sin(an+1.),.9);
    }
    if(d<0.)lay(0.,0.,1.,0.);
    for(int i=0;i<3;i++){                                        // boards, a rail, somebody's door
        vec2 h=hash2(vec2(float(i)+.5,8.));float an=TAU*2.*U+float(i)*2.1,up=.30+.16*float(i);
        vec2 e=vec2(twSpine(up)+cos(an)*(10.+4.*up),2.4+25.6*up+1.4*sin(an*2.)),v=rot(an+h.x*6.)*vec2(1.1,0);
        if(sdSeg(o,e-v,e+v)<.95){INK=0.;SPECK=1.;}
    }
}
// The wagon running from it, in OLED pixels up from the rut under its middle: ink against
// the bright sky, with a line of light let in between canvas and box.
void runaway(vec2 o){
    float hop=.5*sin(TAU*7.*U);vec2 b=rot(-.03-.035*sin(TAU*5.*U))*(o-vec2(0,4.6+hop))+vec2(0,4.6);
    float y=(b.y-8.)/7.,end=8.6+2.4*y*y,top=15.6-.030*b.x*b.x;
    float d=max(max(abs(b.x)-end,b.y-top),8.-b.y);               // the bonnet leans out over both ends
    if(d<0.)INK=0.;
    if(abs(b.x)<8.6&&abs(b.y-5.4)<1.7)INK=0.;
    for(int i=0;i<2;i++){
        float R=i==0?3.1:3.9;vec2 q=o-vec2(i==0?-6.2:6.0,R+.2);float l=length(q),a=atan(q.y,q.x)-TAU*float(9+i)*U*(i==0?1.:.8);
        if(l<R+.7)INK=(abs(l-R)<.62||l<.8||abs(sin(a*2.))*l<.42)?0.:1.;
    }
}
// The wagon going up, as one white shape: a wall of it with long tongues out of the top,
// each one leaning, whipping and coming to a point. o in OLED pixels from the lower left.
float burning(vec2 o){
    float t=TAU*U,x=o.x,y=o.y,d=1e3;
    float wall=(17.+1.2*sin(x*.31-3.*t)+1.*sin(x*.17+4.*t+1.))*ease(0.,16.,x+1.8*sin(y*.4-5.*t))*(1.-ease(116.,130.,x+1.8*sin(y*.4-6.*t+2.)));
    wall=max(wall,(28.+.9*sin(x*.5-4.*t)+.7*sin(x*.33+3.*t))*max(bump(4.,15.,34.,46.,x),bump(91.,102.,115.,125.,x)));   // never lower than their hats
    d=y-wall;
    const vec4 F[12]=vec4[12](vec4(6.,15.,4.5,.1),vec4(15.,31.,7.5,.55),vec4(28.,43.,11.5,.0),vec4(43.,36.,7.5,.4),vec4(54.,41.,7.,.75),vec4(64.,33.,5.5,.2),
        vec4(73.,42.,7.,.6),vec4(83.,32.,6.,.9),vec4(95.,40.,8.,.35),vec4(110.,42.,11.,.7),vec4(119.,27.,6.,.15),vec4(125.,16.,4.,.45));
    for(int i=0;i<12;i++){
        float n=3.+float(i%3),ph=F[i].w,H=F[i].y*(1.+.07*sin(n*t+TAU*ph)+.05*sin((n+3.)*t+ph*17.)),k=y/H;
        if(k>1.)continue;
        float cx=F[i].x+(1.5+2.6*k)*k*sin(TAU*(1.1*k+ph)-n*t)+1.5*k*k*sin(TAU*(2.*k-ph)-(n+3.)*t);
        d=smin(d,abs(x-cx)-F[i].z*(1.-ease(k))*(1.+.5*k)-.15,2.5);      // round in the crotch, sharp at the tip
    }
    return step(d,0.);
}
void over(vec2 uv){
    if(TAKE==10){
        float t=clockT(),x=uv.x-.6857*U*1.;                      // drifts going by under them
        float w=TAU*x/.6857;
        if(uv.y<-.196+.024*sin(w)+.022*sin(2.*w+1.3))INK=1.;
        // curtains of it, flat out from the left, and once a loop one that takes everything
        vec2 q=uv+vec2(0,.05*sin(uv.x*3.+1.)-.10*uv.x);
        float gust=bump(.10,.34,.42,.66,U),n=fxRise(vec2(q.y*7.,q.x*1.35),1.55,t,5.);
        if(n>mix(.80,.50,gust)+.12*(1.-gust)*ease(-.60,-.75,uv.x)+.10*(noise(uv*vec2(5.,13.))-.5))INK=1.;
        for(int i=0;i<12;i++){
            vec2 h=hash2(vec2(float(i),12.));float v=5.+floor(3.*h.y);
            vec2 c=vec2(fract(h.x+v*U)*2.3-1.15,mix(-.2,.24,h.y));c.y-=.10*c.x;
            if(sdSeg(uv,c,c-vec2(.035+.02*h.x,-.004))<PIX*.55){INK=1.;SPECK=1.;}
        }
    }
    if(TAKE==9){
        steer(rot(.16)*(uv-vec2(-.60,.055))/.335);
        for(int i=0;i<5;i++){                                    // it falls away out of the cup
            float g=(U-.575-.030*float(i))/.085;if(g<0.||g>1.)continue;
            vec2 h=toScreen(C,SA[0]+vec3(-.16,.02,0)).xy,o=uv-mix(h,vec2(.02+.02*float(i&1),-.135),vec2(sqrt(g),g*g));
            if(abs(o.x)<PIX*.8&&abs(o.y)<PIX*1.3){INK=1.-INK;SPECK=1.;}
        }
    }
    if(TAKE==8){
        for(int k=0;k<2;k++){                                    // two yoke at a run, one after the other
            vec2 o=(uv-vec2(-.615-.145*float(k),-.204))/PIX/.72;float ph=TAU*(9.*U+.35*float(k)),b=.55*sin(ph*2.);
            o.y-=b*.5;
            float d=sdLimb(o,vec2(-3.2,6.3-.3*b),vec2(3.4,6.0+.3*b),2.3,2.0);
            d=min(d,sdLimb(o,vec2(-4.5,6.6),vec2(-6.6,5.4+.6*b),1.5,.95));
            d=min(d,sdSeg(o,vec2(-6.,7.),vec2(-7.4,8.8))-.55);
            for(int j=0;j<4;j++){                                // legs, gathered and flung
                float x=j<2?-3.2:3.6,a=ph+float(j&1)*.9+(j<2?0.:2.6);
                vec2 kn=vec2(x-1.1*sin(a),3.0),ft=vec2(x-3.1*sin(a),.2+1.2*max(cos(a),0.)-b*.5);
                d=min(d,min(sdSeg(o,vec2(x,5.2),kn)-.75,sdSeg(o,kn,ft)-.55));
            }
            d=min(d,sdSeg(o,vec2(4.,7.2),vec2(12.,5.6))-.5);
            if(d<0.)INK=0.;
        }
        runaway((uv-vec2(-.385,-.212))/PIX);
        // brush going by along the skyline
        float bx=uv.x*2.6-5.*U,ci=floor(bx);
        for(int j=-1;j<2;j++){
            vec2 h=hash2(vec2(mod(ci+float(j),5.),21.)),c=vec2((ci+float(j)+.5+.6*(h.x-.5)+5.*U)/2.6,-.210);
            float w=.030+.035*h.y;if(length((uv-c)/vec2(w,w*.55))-1.+.5*noise(uv*40.-vec2(5.*U/2.6*40.,0.))<0.)INK=0.;
        }
        twister(panel(uv));
    }
    if(TAKE==7){                                                 // grass, turning over with the ground it stands on
        float g=1.;
        g=min(g,tuft(uv,vec2(.80,-.27),.24,6,.06,1.));g=min(g,tuft(uv,vec2(.17,-.27),.17,5,.05,2.));
        g=min(g,tuft(uv,vec2(-.95,-.27),.27,6,.06,3.));
        if(g<0.)INK=1.-INK;
    }
    if(TAKE==11)hungry(panel(uv));
    if(TAKE==5)picking(uv);
    if(TAKE==3)strayed(uv);
    if(TAKE==4){
        float ft,fp;fxCard(C,vec3(.1,.05,2.2),uv,ft,fp);         // behind the wagon and the two of them
        fxLight(burning(panel(uv)),ft);
        for(int i=0;i<4;i++){                                    // sparks off the ends of it, up and out
            vec2 h=hash2(vec2(float(i)+.5,17.));float g=fract(.27*float(i)+2.*U),s=i<2?-1.:1.;
            vec2 e=vec2(s<0.?18.-13.*g-4.*h.y:119.+6.*g+2.*h.y,15.+19.*g)+vec2(1.2*sin(TAU*(2.*g+h.y)),0);
            if(sdBox(panel(uv)-e,vec2(.62))<0.&&ft<DEPTH){INK=1.;SPECK=1.;}
        }
    }
}
// March, normal and shadow in one loop, so the whole set is compiled only once.
// Leaves M and Q for the surface. Returns the distance, or -1.
float trace(vec3 ro,vec3 rd,out vec3 v,out vec3 n,out vec3 l,out float sh){
    const vec3 K[4]=vec3[4](vec3(1,-1,-1),vec3(-1,-1,1),vec3(-1,1,-1),vec3(1,1,1));
    float t=NEAR,ts=0.,r=1.,u=LAY==1?1.:HEADS,fine=PIX/FOC*.12;int ph=0,k=0,m=0;vec3 q0=vec3(0),q=ro+rd*t;
    v=n=l=vec3(0);sh=1.;
    for(int i=0;i<330;i++){
        float d=map(q);
        if(ph==0){
            if(d<fine*t*.5+1e-4){ph=1;m=M;q0=Q;v=q;q=v+K[0]*.5773*EPS;continue;}
            t+=d*.88;if(t>FAR||i>230)return -1.;q=ro+rd*t;
        }else if(ph==1){
            n+=K[k]*d;k++;
            if(k<4)q=v+K[k]*.5773*EPS;
            else{
                n=normalize(n);l=TAKE==11&&(m<20||m==TIN)?normalize(vec3(-.45,-.05,-.9)):POINT?normalize(L-v):L;ph=2;HIDE=false;ts=.03*u;
                if(TAKE==7&&m!=GROUND){v=ro+rd*(.42*ro.z-ro.y)/(rd.y-.42*rd.z);n=vec3(0,1,0);}   // ask the hill behind it
                q=v+n*.015*u+l*ts;
            }
        }else{
            r=min(r,14.*d/ts);if(r<.004||ts>REACH)break;
            ts+=clamp(d,.012*u,.5*u);q=v+n*.015*u+l*ts;
        }
    }
    M=m;Q=q0;sh=step(.5,r);return t;
}
void shoot(vec2 uv){
    FXLOOP=SEC;TT=20.+1.1*sin(TAU*U);
    if(TAKE==0){sickroom(panel(uv));return;}
    dress(uv);if(TAKE==5)bush(uv);
    vec3 rd=ray(C,uv),v,n,l;float sh;HIDE=TAKE==7;
    float t=trace(C.ro,rd,v,n,l,sh);
    if(t>0.)paint(uv,v,n,rd,l,t,sh);
    over(uv);
}
#include "head.glsl"
