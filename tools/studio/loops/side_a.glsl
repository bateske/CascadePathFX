// The road from the side, landmarks 0 to 8. The wagon stays put and the country
// slides by. Sky first, then the far country and the landmark, the road, the
// company, and last whatever sweeps past close to the lens.
//@ loop side-00-roll frames=512 size=128,48 arg=0 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-00-rest frames=128 size=128,48 arg=100 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-01-roll frames=512 size=128,48 arg=1 fps=31.25 sharp=.8 hold=.05 key=-.7,.7
//@ loop side-01-rest frames=128 size=128,48 arg=101 fps=31.25 sharp=.8 hold=.05 key=-.7,.7
//@ loop side-02-roll frames=512 size=128,48 arg=2 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-02-rest frames=128 size=128,48 arg=102 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-03-roll frames=512 size=128,48 arg=3 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-03-rest frames=128 size=128,48 arg=103 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-04-roll frames=512 size=128,48 arg=4 fps=31.25 sharp=.8 hold=.05 key=-.7,.7
//@ loop side-04-rest frames=128 size=128,48 arg=104 fps=31.25 sharp=.8 hold=.05 key=-.7,.7
//@ loop side-05-roll frames=512 size=128,48 arg=5 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-05-rest frames=128 size=128,48 arg=105 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-06-roll frames=512 size=128,48 arg=6 fps=31.25 sharp=.8 hold=.05 key=.3,.9
//@ loop side-06-rest frames=128 size=128,48 arg=106 fps=31.25 sharp=.8 hold=.05 key=.3,.9
//@ loop side-07-roll frames=512 size=128,48 arg=7 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-07-rest frames=128 size=128,48 arg=107 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-08-roll frames=512 size=128,48 arg=8 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
//@ loop side-08-rest frames=128 size=128,48 arg=108 fps=31.25 sharp=.8 hold=.05 key=-.4,.9
// The long miles in between: the same country before its landmark has come over the horizon.
//@ loop side-prairie frames=512 size=128,48 arg=204 fps=31.25 sharp=.8 hold=.05 key=-.7,.7
//@ loop side-plains frames=512 size=128,48 arg=206 fps=31.25 sharp=.8 hold=.05 key=.3,.9
#include "core.glsl"
// Every library clock runs on this instead, so each loop closes on itself.
float TT;
#define T TT
#include "march.glsl"
#include "sky.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "land.glsl"
#include "nature.glsl"

// ---- the road ------------------------------------------------------------
const float PXM=9.;                                 // pixels in a metre at the wagon
const float OXS=.92;                                // the oxen, a size down so two yoke fit
// Everything the company does repeats four times in a loop, exactly, so the
// packer can quote the first quarter for the other three.
const float LAP=4.*4.*OXSTRIDE*OXS;                 // metres of road in a loop: 16 ox steps
const float WAGX=90.;                               // where the wagon stands, pixels from the left
bool ROLL,OPEN;int SITE;                            // OPEN: a road with no landmark on it yet
float X,G;                                          // metres covered, and the same as a share of the loop
vec2 P;                                             // pixels: x from the left, y up from the wheels
vec3 RO,RD;
// what each place asks of the company
vec3 KEY;float RIMS=0.;int MODE=0;          // 0 ink on white, 1 lit on black, 2 glowing against the sun, 3 night
const int INKED=0,LIT=1,GLOWING=2,NIGHT=3;

// ---- things that come round ---------------------------------------------
float pn1(float x,float n){float i=floor(x),f=x-i;f=f*f*(3.-2.*f);return mix(hash(mod(i,n)+.5),hash(mod(i+1.,n)+.5),f);}
float pn(vec2 p,float n){
    vec2 i=floor(p),f=p-i;f=f*f*(3.-2.*f);float a=mod(i.x,n),b=mod(i.x+1.,n);
    return mix(mix(hash(vec2(a,i.y)),hash(vec2(b,i.y)),f.x),mix(hash(vec2(a,i.y+1.)),hash(vec2(b,i.y+1.)),f.x),f.y);
}
float cyc(float n,float ph){return sin(TAU*(U*n+ph));}
// Noise that lives in time and returns. n turns a loop.
float live(vec2 p,float n,float r){return noise(vec3(p.x+r*cos(TAU*U*n),p.y,40.+r*sin(TAU*U*n)));}
// Distance in x from a thing that slides `span` pixels in a loop and sits at `at` when G is 0.
// Layers move by whole pixels, all together: no crawl on the edges, and the packer
// can copy them from the frame before. A loop is 512 frames, so a span of 128 steps
// every fourth frame, FAR every third, the soil every second and what is close to
// the lens (512) every one. Other spans limp.
const float FAR=170.;
float slid(float span){return floor(span*G+.5);}
float lay(float span,float at){return mod(P.x-at-slid(span)+span*.5,span)-span*.5;}
float along(float span){return P.x-slid(span);}         // the same layer as a strip, repeats every span
float bx(vec2 p,vec2 a,vec2 b){return step(a.x,p.x)*step(p.x,b.x)*step(a.y,p.y)*step(p.y,b.y);}
float seg(vec2 p,vec2 a,vec2 b,float r0,float r1){return step(sdLimb(p,a,b,r0,r1),0.);}

// Where a point of the set lands on the picture, and the spot on the set that lands
// at x with its feet on y. s is how much bigger than the wagon's company it stands:
// 1.25 is three metres nearer to us.
vec2 seen(vec3 w){float s=16./(16.+w.z);return vec2(WAGX-24.3+(w.x+2.7)*PXM*s,.6*PXM+(w.y-.6)*PXM*s);}
vec3 spot(float x,float y,float s){return vec3(-2.7+(x-WAGX+24.3)/(PXM*s),.6+(y/PXM-.6)/s,16./s-16.);}
// ---- the wagon, drawn ------------------------------------------------------------
// At forty pixels a model of a prairie schooner prints as a box with pillows on it, so
// the wagon is drawn straight on the picture: one long swayed line over the top, highest
// at the ends, and both ends leaning out over a boat of a bed. The same words stand in
// side_a and side_b. q is in pixels from the road under its middle, x towards the tail.
float SWAY=0.,GALE=0.,CLEAR=1.35;                   // rock in px at the ridge, wind in the cloth, black cut round it
const float HUB2=-11.4,HUB1=11.0,WR2=5.3,WR1=7.1;   // where the axles are, and how big the wheels
int PART;                                           // what the last call drew: 0 nothing, 1 cloth, 2 box, 3 wheel, 4 the dark cut round it
float rise(float x){return x*x*(x<0.?.0118:.0100);} // how the ridge sweeps up to the ends
float keel(float x){return x*x*.0062;}              // and the bed with it
float bowAt(float s,float v){                       // bow s of the hood at height v, -1 the front hoop, 1 the last
    v=sat(v);return s*(s<0.?mix(14.0,20.4,v):mix(14.6,19.0,v))+s*1.3*v*(1.-v)*4.;
}
float cloth(vec2 q,out float v){                    // distance to the hood, less than 0 inside
    float t=fract((q.x+.6)/8.+.5),hem=13.6+keel(q.x)+1.1*(1.-pow(abs(2.*t-1.),2.));
    float top=26.05+rise(q.x)+GALE*.55*sin(q.x*.30+TAU*U*(GALE>0.?8.:1.));
    v=(q.y-hem)/(top-hem);q.x-=SWAY*sat(v);
    float a=(q.y-top)*.93,b=hem-q.y,c=(bowAt(-1.,v)-q.x)*.94,d=(q.x-bowAt(1.,v))*.95;
    return smax(max(a,b),max(c,d),2.);
}
float bows(vec2 q,float v){                         // the hoops under the cloth, and the shade that lies along each: broad at the tie, fine at the ridge
    float g=0.;q.x-=SWAY*sat(v);
    for(int i=0;i<3;i++){float s=-.50+.50*float(i),x=q.x-bowAt(s,v);g=max(g,step(-.5,x)*step(x,mix(1.9,.45,sat(v*1.25)))*step(v,.93));}
    float m=q.x-bowAt(-1.,v);                       // the mouth of it, in shade behind the front hoop
    return max(g,step(1.4,m)*step(m,1.4+3.0*sqrt(max(0.,1.-pow(2.2*v-1.18,2.)))));
}
float tyre(vec2 q,float r,float n,float turn){      // turn in radians, a ring, n spokes and the hub
    float l=length(q);if(l>r)return 0.;
    float k=TAU/n,b=(fract((atan(q.y,q.x)+turn)/k)-.5)*k;
    return max(step(r-1.25,l),max(step(l,1.5),step(abs(l*sin(b)),.52)));
}
// Lays it over the picture. lit 0 is ink on a white ground, 1 a white wagon in the dark.
void schooner(vec2 q,float a1,float a2,float lit){
    PART=0;if(abs(q.x)>27.||q.y<-.5||q.y>36.)return;
    float v,d=cloth(q,v);vec2 b=q-vec2(0,keel(q.x)),h1=q-vec2(HUB1,WR1),h2=q-vec2(HUB2,WR2);
    float box=max(abs(b.x-.6)-16.0-.30*(b.y-8.),max(8.6-b.y,b.y-14.0));
    if(d<CLEAR){INK=0.;PART=4;}
    if(box<0.&&d>(lit>.5?CLEAR:0.)){INK=lit;PART=2;}
    if(d<0.){INK=1.-bows(q,v);PART=1;}
    float gap=min(length(h1)-WR1,length(h2)-WR2);      // each wheel is whole: it takes its own piece of ground along, in front of the box
    if(gap<(lit>.5?1.1:0.)&&(gap<0.||PART==2)){INK=1.-lit;PART=3;}
    if(max(tyre(h1,WR1,6.,a1),tyre(h2,WR2,4.,a2))>.5)INK=lit;
    if(PART>0){SPECK=0.;RIM=0.;ID=2.;DEPTH=20.;}
}
// The hood wants dark round it. White things that pass behind it stop short of this.
float hood(){float v;return max(cloth(P-vec2(WAGX,0.),v),0.);}
// The same, with all the sky that stands over it between its two ends. What slides by
// behind the wagon stays out of there, or it would lie on the ridge like a load on a roof.
float air(){
    vec2 q=P-vec2(WAGX,0.);float v,d=cloth(q,v),e=.4*max(q.y-29.,0.);
    return min(d,max(20.-q.y,max(-20.6-e-q.x,q.x-19.4-e)));
}
// ---- the team -------------------------------------------------------------
bool HITCHED=true;                                  // at rest they are turned out to graze
vec3 TURNOUT=vec3(-6.60,0,-.3),GRAZE=vec3(0);float OTHER=-10.15;
void team(vec3 p,float dist){
    float b=HITCHED?sdBox(p-vec3(6.0,1.05,.2),vec3(4.9,1.2,1.6)):sdBox(p-vec3(7.5,1.1,-1.4),vec3(6.5,1.35,3.2));
    if(b>1.){put(b,OXHIDE,p);return;}
    for(int i=0;i<4;i++){                            // one call to ox(), or the compiler takes all day
        vec3 q=p;float sd,act=1.;
        if(HITCHED){
            int y=i/2,s=i%2;sd=oxSeed(y,s);
            float x=3.45+3.02*float(y)+(s==1?.22:0.)+.06*sin(TAU*dist/LAP*4.+sd*2.);
            bsHead=vec3(0,s==0?0.:.10,0);q-=vec3(x,0,s==0?-.45:.5);
        }else if(i==0){sd=.3;bsHead=GRAZE;q-=vec3(-TURNOUT.x,TURNOUT.yz);}       // two turned out, nose to nose
        else if(i==1){sd=1.6;bsHead=vec3(0,-.55+.06*cyc(1.,.6),0);q-=vec3(-OTHER,0,.3);q.x=-q.x;}
        else break;
        ox(q/OXS,dist/OXS,ROLL?OX_WALK:OX_STAND,1.,sd);
    }
    if(HITCHED||SITE==0||SITE==2||SITE==3||SITE==4)put(HITCHED?sdCap(p,vec3(1.6,.62,0),vec3(6.4,.80,0),.055):sdCap(p,vec3(1.6,.55,0),vec3(3.7,.12,0),.06),CHAIN,p);
    bsHead=vec3(0);
}
// ---- the family -----------------------------------------------------------
vec3 GOAD=vec3(.62,.78,0);int GOADER=0;
// Somebody walking west, n whole steps to the loop so the feet never slide.
Body walker(int who,float n,float ph,vec3 at){
    float s,h,b,w,k;ppBuild(who,s,h,b,w,k);
    return stage(who,poseWalk(U*n+ph,LAP*.6/(n*s)),at,PI);
}
float JX=-8.72;                                     // Jonah, at the leaders' heads
vec3 LAMP=vec3(0);
// Who is on, what they do, where, and which way they face (0 east, PI west).
int WHO[PEOPLE_MAX];Pose DOES[PEOPLE_MAX];vec3 STANDS[PEOPLE_MAX];float WAY[PEOPLE_MAX];
void cue(int who,Pose a,vec3 at,float way){WHO[CASTN]=who;DOES[CASTN]=a;STANDS[CASTN]=at;WAY[CASTN]=way;CASTN++;}
void idle(int who,Pose a,float x,float z,float way){cue(who,a,vec3(x,0,z),way);}   // x metres from the wagon, + is behind it
float beat(float a,float b,float c,float d){return glide(a,b,U)*(1.-glide(c,d,U));}      // up between a and b, down again between c and d
float FLAP,BILLOW;                                  // the blanket: hands up, and the cloth that follows
void troupe(){
    CASTN=0;
    if(ROLL){
        CASTN=3;
        CAST[0]=walker(WHO_JONAH,16.,0.,vec3(JX,0,-1.1));
        if(SITE%3==0){CAST[1]=walker(WHO_ADA,20.,.3,vec3(2.80,0,-.3));CAST[2]=walker(WHO_IDA,24.,.6,vec3(3.62,0,-.5));}
        else if(SITE%3==1){CAST[1]=walker(WHO_NELL,20.,.1,vec3(3.62,0,-.3));CAST[2]=walker(WHO_IDA,24.,.4,vec3(2.78,0,-.5));}
        else{CAST[1]=walker(WHO_EMMET,20.,.2,vec3(3.66,0,-.4));CAST[2]=walker(WHO_ADA,20.,.7,vec3(2.80,0,-.3));}
        if(SITE==6){                                 // the lantern held out in front of him, clear of his coat
            Pose j=poseWalk(U*16.,LAP*.6/(16.*1.03));j.hr=vec4(.54,.10+.02*cyc(32.,0.),-.02,0);j.elbow=.2;
            CAST[0]=stage(WHO_JONAH,j,vec3(JX+.47,0,-1.1),PI);LAMP=outof(CAST[0],handR(CAST[0]));GOADER=-1;
        }
        return;
    }
    HITCHED=SITE==0;GOADER=SITE==0?0:-1;
    Pose st=poseStand(TT*1.5),st2=poseStand(TT*1.5+3.),wave=doWave(poseStand(TT),1.,0.);
    wave.hr=vec4(.12,.42,-.27-.17*cyc(4.,0.),0);wave.side+=.03*cyc(4.,-.1);
    int child=-1;
    if(SITE==0){                 // goodbyes
        GOAD=normalize(vec3(.25,.97,0));Pose j=st;j.hr=vec4(.28,-.20,-.05,0);
        idle(WHO_JONAH,j,JX,-1.1,PI);
        idle(WHO_ADA,st2,2.95,-.3,0.);
        idle(WHO_IDA,wave,3.66,-.5,.2);
    }else if(SITE==1){           // a fiddle under the moon. His arms are drawn in business()
        TURNOUT.x=-8.35;OTHER=-12.;
        Pose j=st;j.hr=vec4(.10,-.26,.10,0);j.hl=vec4(.10,-.24,-.10,0);j.look=vec3(0,-.10+.05*cyc(4.,.1),.10);
        j.lean=.03+.06*cyc(2.,.3);j.hip.x+=.03*cyc(2.,.2);j.toe.y=-.35*max(0.,cyc(4.,.0));j.fr.x=.30;j.fl.x=-.26;j.lag=vec3(-.05+.03*cyc(2.,.5),0,0);
        cue(WHO_JONAH,j,spot(48.,4.6,1.40),0.);
        float s=cyc(2.,0.),h=abs(s);                  // she kicks out one foot and then the other, arms in the air, facing us
        Pose d=poseStand(0.);d.hr=vec4(.02,.16-.32*s,-.48,0);d.hl=vec4(.02,.16+.32*s,.48,0);d.elbow=.6;
        d.hip=vec3(0,-.03+.09*h,.05*s);d.fr=vec3(.04,.20*max(s,0.),-.10-.34*max(s,0.));d.fl=vec3(.04,.20*max(-s,0.),.10+.34*max(-s,0.));d.toe=vec2(.5*h);
        d.yaw=0.;d.twist=0.;d.roll=0.;d.lean=0.;d.side=.14*s;d.look=vec3(0,.12,.16*s);d.lag=vec3(0,.05*h,-.06*s);
        cue(WHO_IDA,d,spot(30.5,0.,1.35),-PI*.5);
        idle(WHO_ADA,st2,3.2,-.3,PI);
    }else if(SITE==2){           // filling the bucket
        Pose k=poseKneel(TT);k.lean=.62+.10*cyc(1.,0.);k.hr=vec4(.42,-.42,-.02,0);k.hl=vec4(.40,-.40,.02,0);
        idle(WHO_ADA,k,-3.3,-.6,PI);
        idle(WHO_IDA,wave,-4.65,-.5,.0);
        idle(WHO_JONAH,st,3.4,-.5,PI);
    }else if(SITE==3){           // hold on to your hat
        Pose j=st;j.hr=vec4(.12,.30,.05,0);j.elbow=.6;j.lean=-.02;j.look=vec3(0,.30,0);j.lag=vec3(-.20,.10,0);j.wind=6.*cyc(3.,0.);
        idle(WHO_JONAH,j,-3.1,-.6,PI);
        Pose a=st2;a.lag=vec3(.18,.04,0);a.lean=.12;a.wind=6.*cyc(3.,.3);a.hr=vec4(.30,-.20,.05,0);
        idle(WHO_ADA,a,3.0,-.5,.0);
        idle(WHO_IDA,a,-4.3,-.6,PI);
    }else if(SITE==4){           // look at that
        Pose j=st;j.hr=vec4(.52,.16+.02*cyc(1.,0.),-.05,0);j.look=vec3(0,.16,0);
        idle(WHO_JONAH,j,-3.5,-.6,PI);
        Pose a=st2;a.look=vec3(0,.25,0);
        idle(WHO_IDA,a,-4.6,-.6,PI);
        idle(WHO_ADA,st2,3.2,-.3,PI);
    }else if(SITE==5){           // noon. A bucket of water over a hot ox
        TURNOUT=spot(38.,0.,1.2);OTHER=-13.;
        float up=beat(.0,.12,.70,.84);
        GRAZE=vec3(.18*sin(TAU*U*9.)*bump(.60,.68,.78,.92,U),.10+.22*bump(.22,.34,.62,.76,U),.24*sin(TAU*U*9.+1.)*bump(.60,.68,.78,.92,U));
        Pose j=st;j.hr=vec4(mix(vec3(.40,-.34,-.02),vec3(.40,.45,-.02),up),0);j.hl=vec4(mix(vec3(.40,-.34,.02),vec3(.42,.43,.02),up),0);
        j.lean=mix(.16,-.10,up)+.10*bump(.12,.26,.60,.72,U);j.elbow=.2;j.look=vec3(0,-.10,0);
        cue(WHO_JONAH,j,spot(60.5,0.,1.35),PI);
        idle(WHO_ADA,st2,3.2,-.3,PI);
    }else if(SITE==6){           // supper
        TURNOUT.x=-13.;OTHER=-15.;
        Pose j=poseSit(TT,.55);float r=beat(.10,.28,.60,.82);
        j.hr=vec4(mix(vec3(.30,-.30,.0),vec3(.50,-.10,.0),r),0);j.hl=vec4(.36,-.30,.0,0);j.lean+=.12*r;     // hands to the warmth
        cue(WHO_JONAH,j,spot(33.5,0.,1.3),0.);
        Pose a=poseSit(TT+2.,.55);a.hr=vec4(.34,-.32,.0,0);a.hl=vec4(.30,-.36,.0,0);a.look=vec3(0,-.12+.06*cyc(1.,.3),0);
        cue(WHO_ADA,a,spot(68.5,0.,1.3),PI);
        Pose d=poseStand(TT+4.);d.lean=.22+.03*cyc(1.,.2);d.hr=vec4(.44,.10,-.02,0);d.hl=vec4(.46,.06,.02,0);d.look=vec3(0,.05,.10);d.fr.x=.02;d.fl.x=-.12;
        cue(WHO_IDA,d,spot(21.5,0.,1.3),0.);          // her arms round her father's neck
        Pose e=st2;e.hr=vec4(.52,.06,-.04,0);e.elbow=.4;e.fr.x=.06;e.lean=.10;
        idle(WHO_EMMET,e,3.25,-.3,PI);
        LAMP=spot(51.,5.,1.3);
    }else if(SITE==7){           // up you come. There is the other side of the world
        TURNOUT.x=-7.7;OTHER=-11.3;
        // She swings the child up off the ground and holds her out to the mountains, feet
        // kicking in the air. A gap of snow between them says it is two people.
        float e=beat(.03,.25,.76,.97);
        Pose a=st2;a.hr=vec4(mix(vec3(.44,-.44,-.02),vec3(.50,.26,-.02),e),0);a.hl=vec4(mix(vec3(.44,-.44,.02),vec3(.50,.26,.02),e),0);
        a.lean=mix(.46,-.12,e)+.015*cyc(3.,0.)*e;a.side=0.;a.hip.y-=.12*(1.-e);a.elbow=.1;a.look=vec3(0,mix(-.25,.28,e),0);a.lag=vec3(-.05*e,0,0);
        cue(WHO_ADA,a,spot(61.5,0.,1.5),PI);
        Pose c=poseStand(0.);float w=beat(.16,.36,.66,.86),k=.13*cyc(6.,0.)*e;c.lean=.12*w;c.side=0.;c.roll=0.;c.yaw=0.;c.twist=0.;c.elbow=.2;
        c.hr=vec4(mix(vec3(.10,-.50,-.05),vec3(.44,.34+.05*cyc(6.,.2),-.02),w),0);c.hl=vec4(mix(vec3(.05,-.50,.05),vec3(.50,.12,.06),w),0);
        c.fr=vec3(.02+k,.10*e,-.10);c.fl=vec3(-.10-k,.06*e,.10);c.toe=vec2(.7*e);c.look=vec3(0,.16*w,0);c.lag=vec3(.04-.4*k,.02,0);
        child=CASTN;cue(WHO_IDA,c,vec3(0),PI);
        idle(WHO_JONAH,st,3.3,-.4,PI);
    }else{                       // the storm has gone over. Shake the wet out of the blankets
        TURNOUT.x=-9.1;OTHER=-13.;
        FLAP=ease(.5-.5*cos(TAU*2.*U));BILLOW=.5-.5*cos(TAU*(2.*U-.13));
        for(int i=0;i<2;i++){
            Pose a=poseStand(TT+float(i)*3.);a.hr=vec4(mix(vec3(.52,.04,-.02),vec3(.42,.36,-.02),FLAP),0);a.hl=vec4(mix(vec3(.52,.04,.02),vec3(.42,.36,.02),FLAP),0);
            a.lean=mix(.14,-.12,FLAP);a.side=0.;a.elbow=.2;a.look=vec3(0,mix(-.12,.22,BILLOW),0);a.lag=vec3(.05*(FLAP-BILLOW),0,0);
            cue(i==0?WHO_ADA:WHO_NELL,a,spot(i==0?31.:65.,0.,1.25),i==0?0.:PI);
        }
        // She ducks when it comes down and jumps for it when it goes up.
        Pose c=poseStand(0.);float up=ease(.30,.80,BILLOW),hop=.16*bump(.55,.90,1.1,1.2,BILLOW);
        c.low=.85*(1.-up);c.lean=.25*(1.-up);c.hr=vec4(mix(vec3(.24,-.36,-.06),vec3(.14,.50,-.20),up),0);c.hl=vec4(mix(vec3(.24,-.36,.06),vec3(-.06,.52,.20),up),0);
        c.hip.y=hop;c.fr.y=c.fl.y=hop;c.toe=vec2(.7*up);c.look=vec3(0,.10+.30*up,0);c.lag=vec3(0,.12*hop,0);
        cue(WHO_IDA,c,spot(48.,0.,1.25),0.);
        idle(WHO_JONAH,st,3.3,-.4,PI);
    }
    for(int i=0;i<CASTN;i++)CAST[i]=stage(WHO[i],DOES[i],STANDS[i],WAY[i]);
    if(child>0){vec3 h=(outof(CAST[0],handR(CAST[0]))+outof(CAST[0],handL(CAST[0])))*.5;CAST[child].at=h-vec3(.10,.60,0);CAST[child].at.y=max(CAST[child].at.y,CAST[0].at.y);}
}
int SET=0;                                          // 1 puts Independence Rock on the stage instead
void scene(vec3 p){
    if(SET==1){independence(p);return;}
    vec3 q=p;q.x=-q.x;
    team(q,X);
    company(p);
    if(GOADER>=0)goad(p,CAST[GOADER],GOAD);
}
// ---- set dressing in the picture plane, all in pixels ----------------------
// A clump of grass: a few long blades out of one root. n blades, h tall.
float clump(vec2 q,float n,float h,float bend,float seed){
    if(abs(q.x)>h*1.5||q.y>h*1.1)return 0.;
    float g=0.;
    for(float i=0.;i<n;i++){
        float r=hash(i*3.1+seed),r2=hash(i*7.7+seed+2.),a=(i+.5)/n*2.-1.,H=h*(.50+.50*r)*(1.-.25*a*a);
        float v=q.y/H;if(v>1.)continue;v=max(v,0.);
        float x=a*h*.42+(a*.30+bend+.16*(r2-.5)+.04*sin(TAU*U*(ROLL?6.:1.)+i+seed))*H*v*v;
        g=max(g,step(abs(q.x-x),max(.62,(1.5+.6*r2)*(1.-v*v))));
    }
    return g;
}
float cattail(vec2 q,float n,float h,float seed){
    float g=clump(q,n+2.,h*.72,.10,seed+3.);
    for(float i=0.;i<n;i++){
        float r=hash(i*2.3+seed),a=(i+.5)/n*2.-1.,H=h*(.62+.38*r);vec2 e=vec2(a*h*.40+.10*H+.4*sin(TAU*U*(ROLL?5.:1.)+i),H);
        g=max(g,seg(q,vec2(a*h*.26,0),e,.75,.65));vec2 d=normalize(e-vec2(a*h*.26,0));
        g=max(g,seg(q,e-d*5.2,e-d*1.4,1.5,1.4));
    }
    return g;
}
float post(vec2 q,float w,float h,float lean){q.x-=lean*q.y;return step(abs(q.x),w*.5*(1.+.12*sin(q.y*.7)))*step(q.y,h+.35*q.x);}
float boulder(vec2 q,float w,float h,float seed){
    float a=q.x/w;if(abs(a)>1.)return 0.;
    float top=h*pow(1.-a*a,.55)*(.80+.35*noise(a*2.6+seed));return step(q.y,top);
}
float smoke(vec2 q,float h,float bend,float n){        // a thread that thickens and breaks as it climbs
    float v=q.y/h;if(v<0.||v>1.)return 0.;
    float x=q.x-bend*h*v*v-(.4+2.2*v)*sin(v*6.5-TAU*U*n);
    return step(abs(x),.62+1.5*v*(1.-v))*step(.30*v,pn1(v*4.-U*n*4.+20.,4.*n));
}
// The strip of road under the wheels. It goes by a little faster than the feet,
// being nearer. Repeats every LAP.
vec2 soil(){return vec2((P.x-(ROLL?floor(256.*U+.5):0.))*LAP/256.,0.);}
float ruts(vec2 g,float cut){           // long level marks, a couple of pixels thick
    float r=P.y*.42;return step(cut,.66*pn(vec2(g.x*15./LAP+r,r+3.),15.)+.34*pn(vec2(g.x*37./LAP,r*1.6),37.));
}

float ROCKT=-1.,ROCKV=0.;                           // Independence Rock, already lit
// ==== 0. INDEPENDENCE. Dawn mist, the town a black cut-out floating on it ====
float WINDOW;
float gable(vec2 q,float w,float h,float r){return step(abs(q.x),w)*step(q.y,h+r*(1.-abs(q.x)/(w+1.)));}
float sidehouse(vec2 q,float w,float h,float r){return step(abs(q.x),w)*step(q.y,h)+step(abs(q.x),w+1.-(q.y-h)*.45)*step(h,q.y)*step(q.y,h+r);}
float townRow(float span,float base){
    float y=P.y-base,g=0.;WINDOW=0.;vec2 q;
    // Courthouse: a square brick block under a white cupola, in the middle of its square.
    q=vec2(lay(span,34.),y);
    g=max(g,bx(q,vec2(-17,-20),vec2(17,8))+bx(q,vec2(-18.5,8),vec2(18.5,9.4)));
    g=max(g,step(abs(q.x),17.-(q.y-9.)*2.2)*step(9.,q.y)*step(q.y,12.5));
    g=max(g,bx(q,vec2(-4.5,10),vec2(4.5,14)));
    g=max(g,bx(q,vec2(-3.4,14),vec2(3.4,17.6))*(1.-bx(vec2(abs(q.x),q.y),vec2(.75,14.4),vec2(2.3,17.))));
    g=max(g,bx(q,vec2(-4.3,17.4),vec2(4.3,18.3))+step(length(q-vec2(0,17.8)),3.2)*step(18.,q.y));
    g=max(g,bx(q,vec2(-.6,19),vec2(.6,23.)));
    g=max(g,step(abs(abs(q.x)-13.),1.3)*step(q.y,14.5)*step(5.,q.y));
    for(float i=-2.;i<=2.;i++)WINDOW=max(WINDOW,bx(q-vec2(i*6.2,0),vec2(-1.05,2.5),vec2(1.05,6.)));
    // The church, steeple towards us.
    q=vec2(lay(span,103.),y);
    g=max(g,sidehouse(q-vec2(12,0),10.,5.5,6.));
    g=max(g,bx(q,vec2(-3.6,-20),vec2(3.6,12))+bx(q,vec2(-4.4,11.5),vec2(4.4,12.7)));
    g=max(g,step(abs(q.x),3.5*(1.-(q.y-12.)/11.))*step(12.,q.y));
    g=max(g,bx(q,vec2(-.6,21),vec2(.6,26.5))+bx(q,vec2(-1.9,23.6),vec2(1.9,24.7)));
    WINDOW=max(WINDOW,max(bx(q-vec2(9,0),vec2(-1,-1),vec2(1,4)),bx(q-vec2(16,0),vec2(-1,-1),vec2(1,4))));
    WINDOW=max(WINDOW,bx(q,vec2(-1,6.5),vec2(1,9.5)));
    // Houses and elms between them.
    g=max(g,sidehouse(vec2(lay(span,68.),y),8.,2.5,4.5));g=max(g,bx(vec2(lay(span,61.),y),vec2(-1.2,2),vec2(1.2,10)));
    g=max(g,gable(vec2(lay(span,82.),y),6.,1.5,5.5));
    g=max(g,gable(vec2(lay(span,146.),y),7.,2.5,6.));g=max(g,bx(vec2(lay(span,150.),y),vec2(-1.1,2),vec2(1.1,9.5)));
    for(int i=0;i<3;i++){
        float s=float(i);q=vec2(lay(span,i==0?8.:i==1?133.:164.),y);
        float a=atan(q.y-8.5,q.x),r=length((q-vec2(0,8.5))*vec2(.82,1.1));
        g=max(g,step(r,6.0+.7*sin(a*5.+s*2.6)+.4*sin(a*9.+s)));g=max(g,step(abs(q.x),1.4)*step(q.y,6.));
    }
    WINDOW*=g;
    return min(g,1.);
}
void back0(){
    INK=1.;
    float span=FAR,base=18.;
    float town=townRow(span,base);
    float mist=base+2.6*(pn1(along(span)*7./span,7.)-.5)*2.+1.2*sin(along(span)*TAU*5./span+TAU*U);
    // It stands up high round the wagon, and the town goes by behind it: a steeple on the
    // ridge of the hood would make a chapel of it.
    float lump=1.5*abs(sin(P.y*.42+.4))+.6*sin(P.y*.9);
    if(P.x>67.-.42*(P.y-18.)-lump&&P.x<111.+lump)mist=99.;          // the tops go into it first, so nothing is left floating
    // The chimney smoke lies back over the town, and has thinned to nothing before the
    // hood hides the chimney, so it never seems to come out of the wagon.
    float cx=P.x-lay(span,ROLL?61.:21.),tall=!ROLL?13.:16.*smoothstep(60.,48.,cx)+16.*smoothstep(118.,128.,cx);
    if(tall>3.&&smoke(vec2(P.x-cx,P.y-base-(ROLL?9.5:14.)),tall,-.42,ROLL?8.:2.)>.5)INK=0.;
    if(P.y>mist-1.&&town>.5)INK=WINDOW;
    // birds up early
    if(P.y<0.){vec2 g=soil();INK=ruts(g,.76);}
}

// Whatever is behind the team stays white up to about y=18, so the silhouettes
// are whole. Landmarks stand above that line, a little way off.

// Still water with a black bank upside down in it. top is the shore, m whether
// the mirrored bank is there. The ripples lie out under the far shore, where
// they do not crowd the team.
float water(float top,float m){
    float d=top-P.y,n=live(vec2(P.x/15.,P.y/2.0),ROLL?4.:2.,.55);
    return m>.5&&n<.72?0.:step(.33*smoothstep(6.5,3.,d),n);
}
// ==== 1. KANSAS RIVER. Moonrise, and the road it lays on the water ==========
vec2 MOON=vec2(40.,29.);float MOONR=11.;
float cotton(vec2 q,float w,float h,float seed){       // a cottonwood far off: a stem and a heap of leaf
    if(abs(q.x)>w*1.6)return 0.;
    float a=atan(q.y-h*.62,q.x),r=length((q-vec2(0,h*.62))*vec2(h*.40/w,1.));
    return max(step(r,h*.36+h*.07*sin(a*3.+seed*3.)+h*.05*sin(a*7.+seed)),step(abs(q.x-.06*q.y),1.1)*step(q.y,h*.6));
}
float farBank(float x0,float y,float span){
    float g=step(y,1.4+1.2*pn1((x0-slid(span))*9./span,9.));
    for(int i=0;i<9;i++){
        float s=float(i),h=hash(s+4.),x=x0-span*(s+.7*h)/9.-slid(span);x=mod(x+span*.5,span)-span*.5;
        g=max(g,cotton(vec2(x,y),4.4+2.8*hash(s+9.),8.+8.*h,s));
    }
    return g;
}
void back1(){
    const float shore=20.,span=128.;
    if(!ROLL){MOON=vec2(55.,25.5);MOONR=13.2;}
    INK=step(length(P-MOON),MOONR);
    // low cloud, lit from behind, lying either side of the disc
    float far=abs(P.x-MOON.x),c=abs(P.y-27.-2.5*(noise(P.x*.06+3.)-.5))-2.6*smoothstep(58.,18.,far)*(.4+noise(P.x*.09));
    if(length(P-MOON)>MOONR+3.&&c<0.)INK=1.;
    bool glade=!ROLL&&abs(P.x-MOON.x)<MOONR+1.;           // where the moon stands on the water it eats the far bank away
    if(!glade&&farBank(P.x,P.y-shore,span)>.5)INK=0.;
    if(P.y<shore){
        float d=shore-P.y,w=2.5*sin(P.y*1.9+TAU*U*(ROLL?4.:2.));
        INK=glade||(!ROLL&&P.x>20.&&P.x<44.)?1.:water(shore,d<4.5?farBank(P.x+w,d*2.6,span):0.);
    }
    if(P.y<0.)INK=P.y<-1.6?ruts(soil(),.77):0.;
    if(!ROLL&&P.y<5.*smoothstep(12.5,5.,abs(P.x-49.))+.9*(noise(P.x*.5)-.5)*step(abs(P.x-49.),11.)&&P.y>-1.)INK=0.;   // the knoll the fiddler stands on
}
// ==== 2. BIG BLUE. Noon in the woods, Alcove Spring falling into its pool ====
// A black ledge right across the picture, and the creek coming over it: level along the
// top, round the lip, straight down. Nothing white stands behind the water anywhere.
float tree(vec2 q,float w,float lean){                // a trunk far off, q from its foot
    return step(abs(q.x-lean*q.y-.5*sin(q.y*.21+w*3.)),w*.5*(1.+.9*exp(-max(q.y,0.)*.8)-.012*q.y));
}
void back2(){
    const float span=128.;
    float x=lay(span,40.),y=P.y;
    // Further on the wood opens. The sun lies in a glade, leaves hang into the top of it
    // and the trees stand in it black, no two alike.
    INK=0.;
    float u=lay(span,101.),ax=along(span)*TAU/span,leaf=42.-11.*pow(max(0.,sin(ax*6.+.9)),.7)-8.*pow(max(0.,sin(ax*9.+3.6)),.8)-1.5*abs(sin(ax*17.+.4*sin(TAU*U*(ROLL?3.:1.))));
    if(y<leaf&&u>-24.+.10*(y-14.)&&u<24.-.12*(y-14.))INK=1.;
    vec2 tq=vec2(u,y-13.5);
    float wood=max(tree(tq+vec2(17.,0),2.6,.06),max(tree(tq+vec2(5.5,0),4.2,-.03),max(tree(tq-vec2(5.,0),1.8,.05),tree(tq-vec2(16.,0),3.2,-.05))));
    wood=max(wood,max(seg(tq,vec2(-6.,10.),vec2(0.,19.5),1.,.75),seg(tq,vec2(15.4,9.),vec2(10.5,18.),.9,.7)));      // a bough forks off here and there
    if(wood>.5)INK=0.;
    // the creek
    const float foot=20.;float d=36.-y,wide=5.3+.035*d+.35*sin(y*.55);
    vec2 lip=vec2(x+wide-3.,y-33.4);
    bool fall=abs(x)<wide&&y>foot-1.&&(y<33.4||(x>-wide+3.?length(vec2(max(x-wide+3.6,0.),y-33.4))<3.6:y<37.));
    float cx=P.x-x,run=cx>100.?17.:17.-15.*smoothstep(48.,64.,cx);                         // the hood hides the fall and must not leave this end of it behind
    if(x<=-wide+3.&&x>-run-1.5*sin(y)&&y>34.6&&y<37.)fall=true;                          // level along the top of the rock
    if(fall){
        INK=1.;
        for(int i=0;i<3;i++){                         // long tears of shadow running down it, blunt below and fine above
            float s=float(i),cx=i==0?-2.5:i==1?.5:3.5,f=fract((y+3.*s)/18.+U*(ROLL?32.:8.)+s*.37),v=f/.62;
            if(v<1.&&y<32.6-s*.5&&y>foot+1.&&abs(x-cx)<.86*sqrt(1.-v)*min(1.,v*7.))INK=0.;
        }
    }
    // the pool: black, with the light lying on it in level bars that slide out from the foot
    float bank=13.3+1.2*pn1(along(span)*11./span,11.);
    if(y<foot-1.&&abs(x)<60.){
        for(int i=1;i<2;i++){
            float s=float(i),yy=16.9-2.*s,w=9.+7.*s+3.*cyc(ROLL?8.:2.,s*.45),o=(3.+3.*s)*cyc(ROLL?4.:1.,s*.3);
            if(abs(y-yy)<.62&&abs(x-o)<w&&abs(x-o-4.+9.*s)>1.6+s)INK=1.;
        }
    }
    // The foot boils: one white cloud of foam in round heaps, no two alike, that swell and sink by
    // turns. It stands cut out in front of the fall, and drops are thrown clear of it. A level edge
    // here would make a pillar on a plinth of the whole thing.
    const vec3 HEAP[5]=vec3[5](vec3(-9.8,17.4,2.7),vec3(-3.6,18.9,4.1),vec3(3.5,18.2,3.4),vec3(9.6,17.6,3.7),vec3(13.6,16.8,1.6));
    float foam=9.;
    for(int i=0;i<5;i++){
        float k=cyc(ROLL?16.:4.,float(i)*.41);vec2 e=vec2(x,y)-HEAP[i].xy-vec2(0.,.9*k);
        e.y*=e.y<0.?2.2:.92;foam=min(foam,length(e)-HEAP[i].z-.4*k);
    }
    if(foam<0.)INK=1.;else if(foam<1.25)INK=0.;
    for(int i=0;i<4;i++){
        float s=float(i),f=fract(U*(ROLL?16.:4.)+s*.29),sd=i%2==0?1.:-1.;
        vec2 e=vec2(sd*(6.+(5.+2.*s)*f),21.5+(13.+3.*hash(s+5.))*f-17.*f*f);
        if(f<.92&&foam>1.3&&length(vec2(x,y)-e)<1.){INK=1.;SPECK=1.;}
    }
    // behind the hood the water is in shade
    if(air()<4.||(P.x>67.-.45*(y-20.)+.8*sin(y*.7)&&P.x<111.&&y>20.))INK=SPECK=0.;
    if(y<bank)INK=1.;
    if(P.y<0.)INK=ruts(soil(),.70);
}
// ==== 3. FORT KEARNY. The storm comes over the parade ground ================
float flash(){return 0.;}   // the storm has pictures of its own, this stretch is seen in fair weather
float flagOn(vec2 q,float h,float len,float fall){     // pole and a colour standing out towards +x
    float g=step(abs(q.x),.75)*step(q.y,h);
    float u=q.x/len;if(u<0.||u>1.)return g;
    float v=q.y-h+1.+1.3*u*sin(u*7.-TAU*U*(ROLL?26.:7.))+u*fall;
    return max(g,step(abs(v+3.),3.+.4*sin(u*9.)));
}
float kearny(float span,float base){
    float y=P.y-base,g=0.;WINDOW=0.;vec2 q=vec2(lay(span,36.),y);
    // two storey quarters with a gallery
    g=max(g,sidehouse(q,13.,8.,4.));g=max(g,bx(q,vec2(-9,9),vec2(-6.6,14.5))+bx(q,vec2(6.6,9),vec2(9,14.5)));
    WINDOW=max(WINDOW,bx(vec2(mod(q.x+13.,5.2)-2.6,q.y),vec2(-1.6,.8),vec2(1.6,3.2))*step(abs(q.x),12.5));
    WINDOW=max(WINDOW,bx(vec2(mod(q.x+13.,5.2)-2.6,q.y),vec2(-1.6,4.6),vec2(1.6,7.))*step(abs(q.x),12.5));
    g=max(g,sidehouse(vec2(lay(span,82.),y),12.,3.5,2.5));g=max(g,sidehouse(vec2(lay(span,109.),y),9.,4.,4.));
    g=max(g,bx(vec2(lay(span,105.),y),vec2(-1.2,5),vec2(1.2,10.)));
    // haystack and corral
    q=vec2(lay(span,134.),y);g=max(g,step(q.y,6.*sqrt(max(1.-q.x*q.x/49.,0.))));
    q=vec2(lay(span,152.),y);g=max(g,step(abs(q.x),8.)*max(step(abs(q.y-2.2),.7),step(abs(q.y-4.4),.7))+step(abs(mod(q.x,6.)-3.),.7)*step(q.y,5.6)*step(abs(q.x),8.));
    return min(g,1.);
}
void back3(){
    const float span=FAR,hor=17.;
    float edge=30.+3.5*sin(P.x*.035+.6)+2.6*(live(vec2(P.x*.07,1.),1.,.35)-.5)*2.+1.6*(live(vec2(P.x*.21,5.),2.,.4)-.5);
    INK=step(P.y,edge);
    if(P.y>edge){                                       // stacked plates with a lit lip
        float u=(P.y-edge)/(4.6+.03*P.x)+.6*(noise(vec2(P.x*.04,P.y*.08))-.5),i=floor(u),lip=fract(u);
        INK=step(.60+.5*noise(vec2(P.x*.05+i*7.,i)),lip)*step(.5,u);
        if(flash()>0.)INK=1.-INK;
    }
    // rain under the far end of it
    float rx=P.x-108.+P.y*.55;
    if(P.y<edge&&P.y>hor&&abs(rx)<17.+3.*sin(P.y*.5))INK=0.;
    float f=kearny(span,hor);if(f>.5)INK=WINDOW;
    vec2 q=vec2(lay(span,4.),P.y-hor);
    if(flagOn(q,21.,13.,1.)>.5)INK=P.y>edge?1.:0.;
    if(abs(P.y-hor-1.+1.2*pn1(along(span)*8./span,8.))<1.1)INK=0.;
    if(P.y<hor-1.)INK=1.;
    if(flash()>0.&&P.y>hor){
        float y=P.y,x=74.+5.*(noise(y*.30+3.)-.5)*3.+3.*(noise(y*.7)-.5);
        if(abs(P.x-x)<1.2)INK=0.;
    }
    if(P.y<0.)INK=P.y<-1.6?ruts(soil(),.77):0.;
}
// ==== 4. CHIMNEY ROCK. The sun is as wide as the world ======================
const vec2 SUN=vec2(43.,5.);const float SUNR=33.;
float spire(float x,float y){                          // a cone of clay, and what the weather left standing on it
    float w=y>24.?2.7+.5*step(.5,noise(y*.45+3.)):3.4+pow(max(24.-y,0.),1.5)*.86;
    x-=.04*(y-17.);float top=35.6+.22*x+.8*step(.4,x);
    return step(abs(x+.3*sin(y*.8)),w+.6*(noise(y*.6+step(0.,x)*9.)-.3))*step(y,top);
}
void back4(){
    const float span=128.;
    float r=length(P-SUN);INK=step(r,SUNR);
    float b=abs(P.y-30.-.05*(P.x-56.))-1.5*smoothstep(17.,4.,abs(P.x-59.));    // long black bars of cloud
    b=min(b,abs(P.y-24.+.03*P.x)-1.3*smoothstep(20.,4.,abs(P.x-66.)));
    b=min(b,abs(P.y-26.5)-1.2*smoothstep(15.,3.,abs(P.x-19.)));
    if(b<0.)INK=0.;
    float sx=lay(span,22.);
    if(!OPEN&&spire(sx,P.y)>.5){float to=sign(SUN.x-P.x);INK=r>SUNR+.5&&spire(sx+to*1.5,P.y)<.5&&abs(P.x-90.)>21.?1.:0.;}
    // the plain smokes with light, and the foot of the rock drowns in it
    float haze=15.5+1.8*sin(P.x*.085+TAU*U)+2.4*(live(vec2(P.x*.055,3.),1.,.35)-.5)+3.*smoothstep(100.,126.,P.x);
    if(P.y<haze)INK=1.;
    if(P.y<0.)INK=P.y<-1.6?ruts(soil(),.77):0.;
}
// One face takes all the sun and the other none. A line of snow keeps the
// black one off the black sky.
void peak(vec2 q,float h,float wl,float wr,float seed){
    float d=h-q.y;if(d<0.||q.y<0.)return;
    float a=-d*wl+2.2*(noise(q.y*.40+seed)-.5)*sat(d*.25),b=d*wr+2.6*(noise(q.y*.33+seed+9.)-.5)*sat(d*.2);
    if(q.x<a||q.x>b)return;
    float ridge=.10*d+4.2*(noise(q.y*.24+seed*3.)-.5)*sat(d*.12);                       // the arete wanders down from the summit
    INK=step(q.x,ridge);
    if(q.x>b-1.15)INK=1.;
    float g=q.x+d*wl*.50+1.6*sin(q.y*.45+seed);if(d>8.&&abs(g)<.30+.09*(d-8.))INK=0.;             // a gully opening downhill
    float k=q.x-ridge-1.6-d*.20;if(d>6.&&abs(k)<.5+.05*d&&q.y<h*.45)INK=1.;                       // a snowfield in the dark
}
// ==== 5. FORT LARAMIE. High noon, a cloud shadow like spilled ink ===========
float fortL(vec2 q,out float lit){                      // adobe walls, corner towers, a blockhouse over the gate
    float g=step(abs(q.x),36.)*step(q.y,7.+.6*noise(q.x*.5));lit=step(q.y,6.2);
    float eave=abs(q.x)-8.6+(q.y-13.)*1.5;
    if(bx(q,vec2(-6.5,0),vec2(6.5,13))>.5){g=1.;lit=(1.-bx(q,vec2(-2.6,0),vec2(2.6,6.5)))*step(q.y,11.8)*(1.-bx(vec2(abs(q.x),q.y),vec2(2.6,8.6),vec2(4.2,10.6)));}
    if(q.y>=13.&&eave<0.&&q.y<18.){g=1.;lit=step(q.x,1.5-(q.y-13.)*.3);}
    for(int i=0;i<2;i++){vec2 b=q-vec2(i==0?-35.:35.,0);
        if(bx(b,vec2(-4.5,0),vec2(4.5,10))>.5){g=1.;lit=step(b.x,2.2)*(1.-bx(b,vec2(-2.4,4.6),vec2(-.6,7.4)))*step(b.y,8.9);}
        if(b.y>=10.&&abs(b.x)<6.4-(b.y-10.)*1.4){g=1.;lit=step(b.x,1.);}}
    return g;
}
// A cloud stands over the wagon's end of the country. Whatever slides behind the hood
// goes into its shadow, or keeps only a lit edge along the top, so the canvas is always
// the one white shape there. 1 in the shadow. Its edge crosses y=20 at `at`, leans over to
// the right by `lean` for every pixel up and waves by `wave`.
float overcast(float at,float lean,float wave){
    return ROLL?step(at+lean*(P.y-20.)+wave*sin(P.y*.5+TAU*U),P.x):0.;
}
void shade(float inside,float rim){                   // call it on a pixel of the landmark
    if(inside<.5)return;
    if(rim<.5){INK=0.;return;}
    if(air()<3.2){INK=0.;ID=0.;RIM=0.;return;}
    ID=9.;DEPTH=900.;RIM=1.1;INK=0.;
}
void back5(){
    const float span=FAR,hor=21.;INK=0.;float was;
    INK=-1.;peak(vec2(lay(span,ROLL?138.:163.),P.y-19.),18.5,1.15,1.0,5.);        // Laramie Peak, away behind the fort
    if(INK>=0.&&P.y>=19.)shade(overcast(68.,-1.,.5),0.);       // the summit goes into the shadow first, so what is left is still a hill
    INK=max(INK,0.);
    float lit,hill=hor-.4+1.0*sin(along(span)*TAU*2./span);
    vec2 q=vec2(lay(span,52.),P.y-hor);
    float un;for(int i=0;i<4;i++)if(fortL(q+vec2(i==0?1.6:i==1?-1.6:0.,i==2?-1.6:0.),un)>.5){INK=0.;ID=0.;RIM=0.;}      // cut clear of the mountain
    if(fortL(q,lit)>.5){INK=ROLL&&q.y<7.&&P.x>60.2?1.:lit;shade(overcast(62.,0.,.5),0.);}      // upright, so a wall ends like a wall, and a lit post stays beside the gate as it goes in
    vec2 f=q-vec2(ROLL?-20.:14.,7);if(q.y>7.&&flagOn(f,11.,9.,.6)>.5){INK=1.;shade(overcast(62.,0.,.5),0.);}
    if(P.y<hill){INK=0.;RIM=0.;}
    if(ROLL){                                        // the fort stands on earth: sunlit plain under it that runs out past both its towers, clear of the man's hat and of the hood
        float u=q.x,top=21.2+.45*sin(u*.07+1.),end=min(67.-abs(u),min(68.5-P.x,P.x-12.5)),deep=(1.1+1.3*sqrt(sat(end/14.))+.6*sin(u*.29))*smoothstep(-1.,4.,end);
        if(abs(u)<41.&&P.y<top+1.1&&P.y>10.)INK=0.;
        if(end>0.&&P.y<top&&P.y>top-deep)INK=1.;
    }
    // the plain lies under a cloud. Its edge spills across the road.
    float n=ROLL?5.:4.,m=ROLL?256.:176.,c=along(m),spill=8.*smoothstep(.58,.90,pn1(c*n/m+(ROLL?.4:1.3),n))+1.1*pn1(c*n*6./m,n*6.);
    if(spill>6.6)spill=20.;
    if(P.y<0.)INK=P.y>-spill?0.:1.-ruts(soil(),.72);
}
// ==== 6. INDEPENDENCE ROCK. Moonlit granite, lantern light, the first stars =
// Where fire or lantern reaches somebody.
float firelit(vec3 p,vec3 n,float ink){
    vec3 d=LAMP-p;float r=length(d);d/=r;
    if(ROLL)return max(ink,step(r,3.2)*step(.05,dot(n,normalize(d+vec3(0,0,-.5)))));
    if(r>4.5)return ink;
    if(seen(p).x<28.)return 1.;                       // the child is small, so all of her
    return step(-.22,dot(n,normalize(d*vec3(1.,.6,.4)+vec3(0,.10,-.42))));
}
void back6(){
    const float span=FAR;
    INK=stars(vec2(P.x-64.,P.y-16.)*PIX,.016,2.)*step(20.,P.y);SPECK=INK;
    if(ROCKT>0.&&(ROLL||P.x<47.)){INK=ROCKV;SPECK=0.;shade(overcast(54.,.45,1.2),1.);}
    // other fires, other families, along the foot of it
    float hill=18.+1.5*pn1(along(span)*9./span,9.);
    if(P.y<hill){INK=0.;SPECK=0.;RIM=0.;}
    // the pool of light on the road
    if(ROLL&&P.y<0.){float t=RO.y/max(-RD.y,1e-4);vec2 g=(RO+RD*t).xz-LAMP.xz;INK=step(length(g*vec2(1.,.8)),3.1+.25*cyc(24.,0.)+.15*cyc(40.,.2));if(P.y<-1.6)INK=max(INK,ruts(soil(),.75));}
    if(!ROLL){                                        // the ground they sit on, lit from the middle
        vec2 g=(P-vec2(51.,-2.2))/vec2(27.+1.2*cyc(7.,0.)+.8*cyc(11.,.2),4.4);
        if(dot(g,g)<1.){INK=1.;SPECK=0.;}
    }
}
// ==== 7. SOUTH PASS. Snow glare under a black sky ===========================
void back7(){
    const float span=128.;INK=0.;vec2 q=vec2(P.x,P.y-18.);
    if(ROLL){peak(q-vec2(63.,0),11.,1.2,1.3,4.);peak(q-vec2(122.,0),15.,1.05,1.1,2.);
        peak(q-vec2(11.,0),13.5,1.1,1.0,7.);peak(q-vec2(38.,0),20.5,.92,.95,1.);}
    else{peak(q-vec2(122.,0),15.,1.05,1.1,2.);peak(q-vec2(31.,0),11.5,1.1,1.1,4.);peak(q-vec2(10.,0),16.5,1.0,1.0,7.);
        // One great field of snow, for the two of them to stand against.
        float d=23.-q.y,r=61.+d*.34+1.3*sin(q.y*.5),b=62.+d*.95;
        if(d>0.&&q.y>=-1.&&P.x<b&&P.x>60.-d*1.6-2.4*(noise(q.y*.4)-.5)*sat(d*.3))INK=step(P.x,r);
        if(d>0.&&q.y>=-1.&&abs(P.x-b)<.8)INK=1.;}
    // black timber on the lower slopes
    float hill=18.+2.*pn1(along(span)*4./span,4.);bool plain=!ROLL&&P.x>40.&&P.x<69.;
    if(P.y<hill&&!plain)INK=0.;
    for(int i=0;i<5;i++){float s=float(i),h=hash(s+2.);if(spruce((vec2(lay(span,span*(s+.8*h)/5.),P.y-hill+1.5))*PIX,(6.+7.*h)*PIX,s,0.)>.5&&!plain)INK=0.;}
    float snow=17.3+1.2*sin(along(span)*TAU*2./span)+.8*sin(along(span)*TAU*5./span);
    if(P.y<snow)INK=1.;
    if(P.y<0.)INK=1.-ruts(soil(),.77);
}
// ==== 8. GREEN RIVER. The storm has gone over and the light comes down ======
void back8(){
    const float span=FAR,shore=ROLL?20.:26.;INK=0.;
    vec2 d=P-vec2(30.,58.);float a=atan(d.x,-d.y);
    const vec3 B[6]=vec3[6](vec3(-.66,.050,0),vec3(-.31,.110,.3),vec3(.0,.040,.55),vec3(.27,.120,.8),vec3(.60,.045,.15),vec3(.84,.060,.6));
    for(int i=0;i<6;i++)INK=max(INK,step(abs(a-B[i].x-.010*cyc(1.,B[i].z)),B[i].y*(1.+.12*cyc(1.,B[i].z+.4))));
    if(P.y>40.6-2.6*abs(sin(P.x*.07+.4))-1.8*abs(sin(P.x*.17+1.+.12*cyc(1.,0.))))INK=0.;    // the lid of cloud they come under
    // castle rocks
    float x=along(span),y=P.y-shore;
    float h=1.2+1.4*pn1(x*20./span,20.);
    const vec4 ROCK[5]=vec4[5](vec4(22.,8.,9.,4.),vec4(47.,5.,5.,2.),vec4(82.,13.,6.,3.),vec4(112.,4.,10.,5.),vec4(136.,9.,6.,2.));   // at, half width, height, how much of it is slope
    for(int i=0;i<5;i++){vec4 r=ROCK[i];float u=abs(lay(span,r.x));
        h=max(h,r.w*(1.-(u-r.y)/(r.w*2.2)));if(u<r.y)h=max(h,r.z+step(u,r.y*.45)*2.2+.8*pn1(x*40./span,40.));}
    if(!ROLL)h*=1.-.8*smoothstep(28.,14.,abs(P.x-48.));
    if(y<h)INK=0.;
    if(y<0.)INK=!ROLL&&y>-9.&&abs(P.x-48.)<20.?1.:water(shore,step(-y,h*.35+.8*sin(P.x*.5+TAU*U*2.)));
    if(P.y<0.)INK=P.y<-1.6?ruts(soil(),.77):0.;
}
float nearby(vec2 o){                                // whatever is going by close to the lens, o pixels away
    const float N=512.;float g=0.,y=P.y+9.+o.y;
    if(ROLL){
        vec2 q=vec2(lay(N,60.)+o.x,y),r=vec2(lay(N,315.)+o.x,y);
        if(SITE==0){                                 // a hitching rail
            g=max(post(q,4.6,29.,.05),post(q-vec2(36,0),4.2,27.,-.04));
            g=max(g,step(abs(q.y-20.6-.05*(q.x-18.)-.004*(q.x-18.)*(q.x-18.)),1.5)*step(abs(q.x-18.),23.));
            g=max(g,clump(r,9.,17.,-.15,3.));
        }else if(SITE==1){g=max(cattail(q,6.,27.,3.),clump(r,9.,16.,-.15,5.));}
        else if(SITE==2){                            // a great trunk, and fern at its foot
            q.x-=.06*q.y;g=step(abs(q.x+1.2*sin(q.y*.11)),5.2+7.*exp(-q.y*.16)+.8*noise(q.y*.3+step(0.,q.x)*7.));
            g=max(g,clump(vec2(lay(N,84.)+o.x,y),9.,19.,.2,2.));g=max(g,clump(r,10.,17.,-.1,6.));
        }else if(SITE==3){g=max(clump(q,11.,21.,.75,3.),clump(r,10.,18.,.8,5.));}
        else if(SITE==4){g=max(boulder(q,15.,14.,3.),clump(vec2(lay(N,82.)+o.x,y),8.,20.,.15,8.));g=max(g,clump(r,9.,17.,-.15,5.));}
        else if(SITE==5){}                           // nothing: black on this black plain it would only bite pieces out of them
        else if(SITE==6&&OPEN)g=max(clump(q,9.,16.,.15,3.),clump(r,8.,12.,-.1,5.));   // the graves lie by the rock
        else if(SITE==6){                            // somebody who came this far
            g=max(seg(q,vec2(1.5,-2),vec2(-.6,25.),1.9,1.7),seg(q,vec2(-6.,16.8),vec2(6.6,18.6),1.7,1.6));
            r.x-=.09*r.y;g=max(g,step(abs(r.x),4.8)*step(r.y,13.+4.6*sqrt(max(0.,1.-r.x*r.x/23.))));
        }else if(SITE==7){g=max(spruce(q*PIX,46.*PIX,3.,.2),spruce((q-vec2(15.,-5.))*PIX,31.*PIX,5.,.2));g=max(g,spruce(r*PIX,30.*PIX,8.,.2));}
        else{g=max(cattail(q,5.,25.,7.),seg(r,vec2(-18.,5.),vec2(12.,12.),3.2,2.4));g=max(g,max(seg(r,vec2(6.,10.),vec2(12.,24.),1.8,.9),seg(r,vec2(-6.,8.),vec2(-12.,19.),1.6,.8)));}
    }
    return g;
}
void front(){
    if(SITE==6){                                     // the graves are pale, and stand clear of everything
        if(nearby(vec2(0))>.5){INK=1.;SPECK=0.;ID=0.;RIM=0.;}
        else if(max(max(nearby(vec2(1.5,0)),nearby(vec2(-1.5,0))),nearby(vec2(0,-1.5)))>.5){INK=0.;SPECK=0.;ID=0.;RIM=0.;}
        return;
    }
    if(nearby(vec2(0))>.5){INK=0.;SPECK=0.;ID=0.;RIM=0.;}
}
// ---- what they have in their hands ------------------------------------------
// Drawn on the picture over the company, so that it is as big and as plain as it must be.
void ink(float on,float tone){if(on>.5){INK=tone;ID=3.;DEPTH=9.;RIM=0.;SPECK=0.;}}
float arm(vec2 a,vec2 b,float u,float f,vec2 pole,float r){
    vec2 e=joint(vec3(a,0),vec3(b,0),u,f,vec3(pole,0)).xy;return max(seg(P,a,e,r*1.15,r),seg(P,e,b,r,r*.9));
}
float tongue(vec2 q,float h,float w,float n,float ph){ // one lick of flame, rooted at 0
    float v=q.y/h;if(v<0.||v>1.)return 0.;
    float x=q.x-h*.16*v*sin(TAU*(U*n-v*.75+ph))-h*.05*v*sin(TAU*(U*(n+4.)-v*1.7+ph*3.));
    return step(abs(x),w*smoothstep(-.35,.22,v)*pow(1.-v,.85));
}
void fiddler(){
    Body j=CAST[0];vec2 c=seen(outof(j,ppChin(j)))+vec2(.6,-.2),s=seen(outof(j,j.sr*j.s));
    vec2 u=normalize(vec2(1.,.20+.05*cyc(2.,.1))),w=vec2(-u.y,u.x),q=vec2(dot(P-c,u),dot(P-c,w));
    float g=max(step(length(q-vec2(2.6,0)),2.4),step(length(q-vec2(6.2,0)),1.9));
    g=max(g,step(abs(q.x-4.4),2.)*step(abs(q.y),1.25));
    g=max(g,step(abs(q.x-10.5),4.)*step(abs(q.y-.2),.70));g=max(g,step(length(q-vec2(14.4,.6)),1.25));
    ink(g,0.);
    ink(seg(P,c+vec2(-1.6,-2.2),c+u*6.-w*1.3,1.1,.9),0.);ink(step(length(q-vec2(10.6,-.5)),1.25),0.);   // his left arm lies along under it
    float k=.5+.5*sin(TAU*U*4.+.5*sin(TAU*U*2.));     // down bow, up bow
    vec2 b=normalize(vec2(.40,1.)),x=c+u*7.8,h=x-b*mix(4.0,9.5,k);
    ink(seg(P,h,h+b*16.5,.66,.60),0.);
    ink(arm(s+vec2(0,-.6),h,5.2,5.4,vec2(-1.,-.7),1.05),0.);ink(step(length(P-h),1.3),0.);
}
void pouring(){
    Body j=CAST[0];vec2 h=(seen(outof(j,handR(j)))+seen(outof(j,handL(j))))*.5+vec2(-3.6,1.2);
    float a=2.0*bump(.13,.25,.60,.70,U);vec2 q=rot(a)*(P-h);               // tips towards the ox
    float in_=step(abs(q.x),2.9+.18*q.y)*step(abs(q.y),3.2),rim=step(abs(q.x),4.0+.18*q.y)*step(abs(q.y),4.3);
    // the water goes over the lip, down on his back, and off it on both sides
    vec2 lip=h+transpose(rot(a))*vec2(-2.6,2.6),hit=vec2(lip.x-3.4,14.4);
    float on=(U-.19)/.07,off=(U-.60)/.07,v=(lip.y-P.y)/(lip.y-hit.y);
    ink(rim,0.);ink(in_,1.);ink(in_*step(abs(q.y-1.6),.55)*step(a,.35),0.);
    if(v>-.12&&v<1.&&v<on&&v>off){
        float x=P.x-mix(lip.x,hit.x,sqrt(max(v,0.)));
        ink(step(abs(x),2.4),0.);ink(step(abs(x),1.35+.35*sin(v*7.-TAU*U*24.)),1.);
    }
    float wet=bump(.25,.28,.62,.68,U);
    for(int i=0;i<6;i++){                             // splashes, thrown up and out
        float s=float(i),f=fract(U*16.+s*.37),sd=(i%2==0?1.:-1.)*(.6+.5*hash(s+2.));
        vec2 e=hit+vec2(sd*9.*f,(9.+4.*hash(s+7.))*f-15.*f*f);
        if(wet>.5)ink(step(length(P-e),1.05),1.);
    }
    float drip=bump(.28,.36,.76,.90,U);
    for(int i=0;i<5;i++){                             // and it runs off underneath
        float s=float(i),f=fract(U*10.+s*.31),x=hit.x-9.+3.6*s;
        if(drip>.4&&f<.9)ink(step(abs(P.x-x),.62)*step(abs(P.y-(7.-7.5*f*f)),1.5),1.);
    }
    float pool=bump(.30,.62,.82,1.,U);vec2 g=(P-vec2(hit.x-1.,-1.))/vec2(.01+12.*pool,1.1);ink(step(dot(g,g),1.),1.);
}
void campfire(){
    vec2 q=P-vec2(51.,.6);
    // smoke first, a pale rope of it winding up into the dark, clear of the flame
    float v=(q.y-18.)/24.;
    if(v>0.){
        float x=q.x-2.-7.*v*v-(.8+2.6*v)*sin(v*7.-TAU*U*3.),w=(1.0+2.1*v)*smoothstep(0.,.18,v+.05)*(.85+.15*sin(v*13.-TAU*U*5.));
        ink(step(abs(x),w+1.1),0.);ink(step(abs(x),w),1.);
    }
    float H=15.5+1.5*cyc(9.,0.),f=0.,key=0.;
    for(int i=0;i<5;i++){
        vec2 o=i==0?vec2(0):i==1?vec2(1.3,0):i==2?vec2(-1.3,0):i==3?vec2(0,-1.3):vec2(0,1.3);
        float t=max(tongue(q+o,H,4.6,8.,0.),max(tongue(q+o+vec2(4.0,0),9.5+1.8*cyc(11.,.3),2.6,9.,.4),tongue(q+o-vec2(4.0,0),8.5+1.8*cyc(10.,.6),2.6,10.,.7)));
        if(i==0)f=t;else key=max(key,t);
    }
    ink(key,0.);ink(f,1.);
    ink(max(seg(q,vec2(-7.2,-1.2),vec2(5.8,1.5),1.25,1.),seg(q,vec2(7.2,-1.3),vec2(-5.6,1.4),1.25,1.)),0.);     // logs
    for(int i=0;i<3;i++){float s=float(i),k=fract(U*3.+s*.36);vec2 e=vec2(-3.5+3.5*s+2.*sin(k*7.+s),14.+20.*k);if(k<.8&&length(q-e)<.75){INK=1.;SPECK=1.;}}
}
void blanket(){
    Body a=CAST[0],b=CAST[1];vec2 h=seen(outof(a,handR(a)))+vec2(.4,0),k=seen(outof(b,handR(b)))-vec2(.4,0);
    float u=(P.x-h.x)/(k.x-h.x);if(u<0.||u>1.)return;
    float env=pow(sin(PI*u),.7);
    float y=mix(h.y,k.y,u)+mix(-.6,4.4,BILLOW)*env+1.0*sin(TAU*(u*1.3-2.*U))*env+.6;
    float d=y-P.y,thick=2.7+1.5*env+.7*sin(TAU*(u*2.+2.*U))*env;
    if(d>0.&&d<thick)ink(1.,0.);
}
void lamp(){                                          // a barn lantern, swinging a little late
    vec2 h=vec2(4.5,seen(LAMP).y+1.6),q=rot(.05*cyc(16.,.1))*(P-h),s=seen(outof(CAST[0],CAST[0].sr*CAST[0].s))+vec2(-1.,-.3);
    float d=-q.y,a=abs(q.x);
    ink(step(a,4.4)*step(1.,d)*step(d,14.4),0.);
    ink(seg(P,s,h,1.,.8),1.);
    ink(step(a,max(.9,(d-1.2)*1.35))*step(.6,d)*step(d,3.6),1.);                            // the ring he holds it by, and its roof
    ink(step(length(vec2(q.x,(d-7.2)*1.05)),2.75),1.);                                      // the glass, round, burning white
    ink(step(a,3.)*step(abs(d-11.6),.75),1.);                                               // the foot
}
void business(){
    if(ROLL){if(SITE==6)lamp();return;}
    if(SITE==1)fiddler();else if(SITE==5)pouring();else if(SITE==6)campfire();else if(SITE==8)blanket();
}
void light(){
    KEY=normalize(vec3(-.4,.35,1.));MODE=INKED;RIMS=0.;
    if(SITE==1){RIMS=1.;KEY=normalize(vec3(-.5,.35,1.));}
    if(SITE==2)RIMS=1.;
    if(SITE==3)GALE=1.6;
    if(SITE==4)RIMS=1.;
    if(SITE==5){MODE=LIT;KEY=normalize(vec3(-.35,.62,-.70));}
    if(SITE==6){MODE=NIGHT;KEY=normalize(vec3(-.40,.62,-.66));}
    if(SITE==8)RIMS=1.;
}
void shoot(vec2 uv){
    SITE=ARG%100;OPEN=ARG>=200;ROLL=ARG<100||OPEN;
    TT=ROLL?.65*sin(TAU*U*4.):.65*sin(TAU*U);
    G=U;
    if(!ROLL)G=SITE==0?.0706:SITE==1?.10:SITE==2?.09:SITE==3?.08:SITE==4?.138:SITE==5?-.288:SITE==6?-.23:SITE==7?.3:.2;X=ROLL?U*LAP:0.;
    P=vec2(uv.x/PIX+64.,uv.y/PIX+16.);
    float d=16.,h=.6;FOC=d*PXM*PIX;
    RO=vec3(-2.7,h,-d);RD=normalize(vec3((P.x-WAGX+2.7*PXM)*PIX,(P.y-h*PXM)*PIX,FOC));
    bsPx=PEOPLE_PX=1./PXM;bsCoat=0.;
    light();troupe();
    SWAY=ROLL?.55*cyc(8.,0.)+.30*cyc(12.,.3):.2*cyc(1.,0.);
    // First pass the rock, second the company. One march, one normal and one
    // shadow in the source keep the compiler quick.
    float t=-1.,sh=1.,px=1./PXM,foc=FOC;vec3 p=vec3(0),n=vec3(0,1,0),l=KEY;bool soilhit=false;
    for(int k=SITE==6&&!OPEN?0:1;k<2;k++){
        vec3 o=RO,d=RD;vec2 far=vec2(8.,26.);float e=.01,off=.02;vec3 sp=vec3(.04,5.,18.);SET=1-k;
        if(k==0){
            float s=ROLL?.56:.43,x=lay(FAR,60.);
            if(abs(x)>62.||P.y<16.)continue;
            FOC=200.*s*PIX;o=vec3(x/s+4.,(P.y-17.)/s+18.,-180.);d=normalize(vec3(0,-.10,1.));far=vec2(20.,340.);e=1.2;off=1.5;sp=vec3(3.,80.,30.);
        }else{FOC=foc;castFor(o,d);}
        t=march(o,d,far.x,far.y);p=o+d*t;
        if(k==1&&(t<0.||P.y<-3.)){
            t=-1.;if(P.y>=0.||(SITE!=5&&SITE!=7))break;
            soilhit=true;p=RO+RD*RO.y/max(-RD.y,1e-4);
        }
        if(t<0.&&!soilhit)continue;
        n=soilhit?vec3(0,1,0):normal(p,e);l=KEY;
        if(k==0)l=normalize(vec3(-.80,.50,-.18));
        else if(soilhit)l=normalize(SITE==5?vec3(.25,.80,.42):vec3(-.45,.62,.50));
                if(k==1)castFor(p,l);
        sh=shadow(p+n*off,l,sp.x,sp.y,sp.z);
        if(k==0){if(p.y>.3){ROCKT=t;ROCKV=paintRock(n,d,l,sh,1.8,0.);}t=-1.;}
    }
    SET=0;FOC=foc;int mat=M;vec3 q=Q;
    if(SITE==0)back0();else if(SITE==1)back1();else if(SITE==2)back2();else if(SITE==3)back3();else if(SITE==4)back4();
    else if(SITE==5)back5();else if(SITE==6)back6();else if(SITE==7)back7();else back8();
    M=mat;Q=q;
    float a1=ROLL?-TAU*4.*U:.3,a2=ROLL?-TAU*5.*U:.5;
    schooner(P-vec2(WAGX,0.),a1,a2,MODE!=INKED?1.:0.);
    if(soilhit&&sh>.5){                              // and its shadow on the road
        float to=-p.z/l.z,ink=INK;vec2 w=vec2(p.x+l.x*to,l.y*to)*PXM;
        if(to>0.){schooner(w,a1,a2,1.);if(PART==1||PART==2)sh=0.;INK=ink;SPECK=ID=RIM=0.;DEPTH=1e4;}
    }
    if(t>0.){
        float behind=INK;px=footprint(t);
        INK=M<20?paintPerson(n,RD,l,sh,px,MODE!=INKED?.28*sh:.03):paintBeast(n,RD,l,sh,px,.03);
        if(MODE!=INKED){
            if(M>9&&M<20)INK=max(INK,step(-.05,dot(n,normalize(vec3(-.45,.45,-.75)))));                             // small and pale, so nearly whole
            // The near ox of each yoke is all the light there is: a head in one piece, the
            // back and the shoulder. His mate stays in his shadow.
            if(M>29){if(p.z>.02&&HITCHED)INK=0.;else if(M==HORN||M==BEASTEYE||(M==OXHIDE&&Q.x>10.&&Q.x<30.))INK=1.;else if(M==OXHIDE)INK=max(INK,step(.12,dot(n,normalize(vec3(-.35,.35,-.75)))));}
        }
        if(MODE==NIGHT&&M>9&&M<20)INK=firelit(p,n,INK);
        if(MODE==INKED){
            INK=0.;
        }
        ID=M<20?3.:4.;DEPTH=t;RIM=MODE==INKED&&behind>.5?0.:RIMS;SPECK=0.;
    }else if(soilhit&&sh<.5)INK=0.;                  // short black shadows on a white road
    business();
    front();
}
#include "head.glsl"
