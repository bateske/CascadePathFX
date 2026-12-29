// Jonah with the long rifle, seen from a little above. Eight ways to face, counter-
// clockwise on screen from right (1 is up and right, 2 is away from us, 6 towards us),
// six poses each: a walk of four, the aim, the shot.
//
// He is a puppet of his own, built in units of one OLED pixel. Every part is there
// because the silhouette needs it: hat, long coat, stride, rifle. Above the belt
// the four steps are the same drawing, a pixel up on the passing step, so the rifle
// stays steady while the legs and the coat tails work. Aiming straight away from us
// or straight at us has no profile to lean on, so square() stages those by hand.
//@ sprite hunter frames=48 size=40,32 anchor=20,28 edge=1 crumb=3 sharp=.6
#include "core.glsl"
#include "march.glsl"
const int COAT=80,HAT=81,FACE=82,LEGS=83,GUN=84,BAND=85;
const float UP=.951,IN=.309;            // what 18 degrees of tilt does to height and to depth
int DIR,POSE;vec2 WAY;bool ARMED;
vec3 P,C,H;                             // hips, chest, head
vec3 fR,fL,kR,kL,tail,lap;              // soles, knees, where the coat hangs behind and in front
vec3 sR,sL,eR,eL,hR,hL,ga,gb;           // shoulders, elbows, hands, butt and muzzle
vec3 W(vec3 v){return vec3(v.x*WAY.x-v.z*WAY.y,v.y,v.x*WAY.y+v.z*WAY.x);}      // his frame to the world. x ahead, z to his left
vec3 I(vec3 p){return vec3(p.x*WAY.x+p.z*WAY.y,p.y,p.z*WAY.x-p.x*WAY.y);}
vec3 screen(vec2 v,float z){return vec3(v.x,v.y*UP-z*IN,v.y*IN+z*UP);}         // from the picture plane to the world
vec2 flat2(vec3 p){return vec2(p.x,p.y*UP+p.z*IN);}
void pose(){
    float a=float(DIR)*PI*.25;WAY=vec2(cos(a),sin(a));
    bool walk=POSE<4,pass=walk&&(POSE&1)==1;float s=POSE<2?1.:-1.;
    P=vec3(0,pass?11.05:10.,0);C=P+vec3(.6,4.6,0);H=C+vec3(.5,3.7,0);
    vec3 lead=vec3(4.6,0,0),back=vec3(-4.8,1.1,0),stand=vec3(.2,0,0),swing=vec3(-2.2,3.2,0);
    fR=walk?(POSE==0?lead:POSE==1?stand:POSE==2?back:swing):vec3(-3.8,0,0);
    fL=walk?(POSE==0?back:POSE==1?swing:POSE==2?lead:stand):vec3(3.6,0,0);
    fR.z=walk?-1.8:-2.4;fL.z=walk?1.8:2.4;
    if(DIR==2||DIR==6&&walk){fR.z=-2.4;fL.z=2.4;}   // square on, a sliver of light between the boots
    tail=vec3(walk?(pass?-2.4:-3.2):-2.,pass?8.2:7.4,walk?.6*s:0.);lap=vec3(walk?1.3:1.2,7.6,0);
    sR=C+vec3(0,.4,-2.4);sL=C+vec3(0,.4,2.4);
    if(walk){
        // At the ready. The barrel leads, leaning out where his body would hide it. When he
        // comes down the picture it points down too, and coming straight at us he carries it
        // low across him, the barrel standing clear of the coat.
        const vec3 g[8]=vec3[8](vec3(1.,.8,-2.6),vec3(1.,.8,-2.6),vec3(1.,1.,-3.),vec3(1.6,.8,-1.4),vec3(1.,.8,-2.4),vec3(1.8,1.4,-1.6),vec3(2.6,2.6,-1.2),vec3(2.,1.4,-1.6));
        const vec3 d[8]=vec3[8](vec3(.84,.44,0),vec3(.84,.44,-.1),vec3(.4,.75,-.5),vec3(.7,.42,.5),vec3(.84,.42,0),vec3(.8,-.20,-.35),vec3(.25,-.22,.93),vec3(.8,-.20,.35));
        vec3 q=W(P+g[DIR]),v=W(normalize(d[DIR]));
        ga=q-v*3.2;gb=q+v*12.5;hR=q;hL=q+v*5.;
    }else{                                       // square() has the last word on 2 and 6
        const vec2 aim[8]=vec2[8](vec2(1,0),vec2(.84,.42),vec2(.36,.62),vec2(-.84,.42),vec2(-1,0),vec2(-.84,-.42),vec2(.11,-.36),vec2(.84,-.42));
        const float z[8]=float[8](0.,.34,1.,.34,0.,-.34,-.8,-.34);
        vec3 v=normalize(screen(aim[DIR],z[DIR])),q=W(C+vec3(1.2,.6,-1.9))-v*(POSE==5?2.:0.);
        ga=q-v*1.5;gb=q+v*(POSE==5?12.:14.5);hR=q+v*2.2;hL=q+v*7.;
        H=C+vec3(1.,3.6,-.5);
        if(POSE==5){C.x-=.7;H.x-=1.2;H.y+=.2;}
    }
    if(DIR%4==2)H.z+=DIR==2?-.5:.5;             // the crown sits on whole pixels, so the dent is one of them
    P=W(P);C=W(C);H=W(H);fR=W(fR);fL=W(fL);sR=W(sR);sL=W(sL);tail=W(tail);lap=W(lap);
    vec3 hipR=P+W(vec3(0,0,-1.1)),hipL=P+W(vec3(0,0,1.1));
    kR=joint(hipR,fR+vec3(0,1.,0),5.1,5.1,W(vec3(1,0,0)));kL=joint(hipL,fL+vec3(0,1.,0),5.1,5.1,W(vec3(1,0,0)));
    eR=joint(sR,hR,3.7,3.7,W(vec3(-.6,-1.,-.6)));eL=joint(sL,hL,3.9,3.9,W(vec3(-.2,-1.,.5)));
}
// Squared up, aiming straight away from us or straight at us, he is staged on the
// picture plane instead: x across, y up from the soles, z into the picture. Seen end
// on the rifle would be a dot on his belly, so when he faces us it slants down across
// him from the shoulder, past the knee, and shows its whole length.
bool SQUARE;vec3 fA,fB,eA,eB,hA,hB,sA,sB,hip,neck;      // A is the side on our left
void square(){
    float k=POSE==5?1.:0.;                       // the kick of the shot
    if(DIR==2){
        fA=vec3(-3.9,1.1,2.);fB=vec3(3.8,0,-2.);hip=vec3(-.3,8.2,0);neck=vec3(-1.3,14.2-k,0);
        sA=vec3(-4.2,13.2-k,0);sB=vec3(2.8,13.2-k,0);
        eA=vec3(-8.7,10.8-k,1.);hA=vec3(-3.2,10.8-k,1.);eB=vec3(9.2,11.8-k,-1.);hB=vec3(5.2,15.2-k,-1.);
        ga=vec3(4.3,11.8-k,-2.);gb=vec3(7.,POSE==5?19.2:25.4,-2.);H=vec3(-1.5-k,16.6-k,0);
    }else{
        fA=vec3(-5.6,1.,2.);fB=vec3(.4,0,-2.);hip=vec3(-1.4,8.2,0);neck=vec3(0.-.6*k,14.2+.3*k,0);
        sA=vec3(-3.4,13.8+.3*k,0);sB=vec3(2.8,13.9+.3*k,0);
        eA=vec3(-7.2,10.4,0);eB=vec3(6.6,12.,-1.);hA=vec3(-1.2,11.4,-2.);hB=vec3(5.2,8.2,-2.);
        ga=vec3(-1.4-.8*k,13.4+1.*k,-5.);gb=k>0.?vec3(7.6,4.5,-5.):vec3(10.2,1.2,-5.);H=vec3(.5-k,18.+k,0);
    }
    H=screen(H.xy,H.z);ga=screen(ga.xy,ga.z);gb=screen(gb.xy,gb.z);
}
void standing(vec3 w){
    vec3 p=vec3(w.x,flat2(w).y,w.z*UP-w.y*IN);
    for(int i=0;i<2;i++){
        float o=i==0?-1.:1.;vec3 f=i==0?fA:fB,h=hip+vec3(1.6*o,0,0),n=mix(h,f,.5)+vec3(.4*o,.4,0);
        put(min(min(sdLimb(p,h,n,1.7,1.35),sdLimb(p,n,f+vec3(0,1.,0),1.35,1.1)),sdLimb(p,f+vec3(0,.9,0),f+vec3(o*1.1,.75,0),1.,.8)),LEGS,p);
    }
    bool away=DIR==2;vec3 b=hip+vec3(0,away?1.8:1.2,0);
    float d=smin(sdLimb(p,neck-vec3(0,2.4,0),b,away?2.7:3.7,away?2.1:3.6),min(sdLimb(p,b,hip+vec3(-2.,-1.4,0),away?2.4:3.,1.9),sdLimb(p,b,hip+vec3(2.,-1.4,0),away?2.4:3.,1.9)),1.);
    d=smin(d,sdLimb(p,sA,sB,1.35,1.35),.8);
    d=min(d,min(sdLimb(p,sA,eA,1.35,1.15),sdLimb(p,eA,hA,1.15,1.05)));
    d=min(d,min(sdLimb(p,sB,eB,1.35,1.15),sdLimb(p,eB,hB,1.15,1.05)));
    d=min(d,sdLimb(p,neck,vec3(H.x,neck.y+1.5,0),1.5,1.5));
    put(d,COAT,p);
    put(sdLimb(w,ga,gb,1.05,1.),GUN,w);put(sdLimb(w,ga,mix(ga,gb,.3),1.4,1.05),GUN,w);
}
void leg(vec3 p,vec3 h,vec3 k,vec3 f,float toe){
    vec3 a=f+vec3(0,1.,0);
    float d=min(sdLimb(p,h,k,1.2,1.),sdLimb(p,k,a,1.,.85));
    put(min(d,sdLimb(p,a-vec3(0,.1,0),f+W(vec3(1.9,.8+toe,0)),.9,.75)),LEGS,p);
}
void head(vec3 p);
void scene(vec3 p){
    if(SQUARE){standing(p);head(p);return;}
    leg(p,P+W(vec3(0,0,-1.1)),kR,fR,POSE==0?.7:0.);leg(p,P+W(vec3(0,0,1.1)),kL,fL,POSE==2?.7:0.);
    // Coat: narrow at the belt, long skirts that the stride throws open.
    const vec3 wide=vec3(1,1,.60);
    vec3 w=P+vec3(0,1.4,0),q=I(p-w)*wide;
    float d=smin(sdLimb(q,vec3(0),I(tail-w)*wide,1.35,2.),sdLimb(q,vec3(0),I(lap-w)*wide,1.35,1.9),1.);
    q=I(p-C);q.z*=.78;
    d=smin(d,sdLimb(q,vec3(0,.1,0),I(w-C)*vec3(1,1,.78),1.9,1.35),1.);
    d=smin(d,sdLimb(p,sR,sL,1.2,1.2),.8);
    d=min(d,min(sdLimb(p,sR,eR,1.15,1.),sdLimb(p,eR,hR,1.,.9)));
    d=min(d,min(sdLimb(p,sL,eL,1.15,1.),sdLimb(p,eL,hL,1.,.9)));
    put(d,COAT,p);
    head(p);
    if(ARMED){put(sdLimb(p,ga,gb,.85,.82),GUN,p);put(sdLimb(p,ga,mix(ga,gb,.22),1.25,.9),GUN,p);}
}
// Head and hat are turned up to the lens, or the brim would hide the face.
void head(vec3 p){
    vec3 o=p-H;float e=.27;o.yz=vec2(cos(e)*o.y+sin(e)*o.z,cos(e)*o.z-sin(e)*o.y);vec3 h=I(o);
    put(sdLimb(h,vec3(.15,.1,0),vec3(.5,-1.2,0),SQUARE?2.75:2.5,SQUARE?2.2:1.8),FACE,h);
    h-=vec3(-.1,2.,0);
    float r=length(h.xz*vec2(.92,1.)),y=h.y-.006*h.x*h.x-.022*h.z*h.z;
    put(length(vec2(max(r-4.3,0.),y))*.85-.62,HAT,h);
    vec3 q2=h-vec3(-.3-.10*h.y,2.3,0);float c=sdCyl(q2*vec3(.90,1,1),2.2-.10*q2.y,2.0)-.25;
    if(DIR!=6||SQUARE)c=smax(c,1.1-length(vec2(h.y-5.1-.10*h.x,h.z)),.2);   // from the front the dent would leave him two ears
    put(c,h.y<1.75&&h.y>.6?BAND:HAT,h);
}
void shoot(vec2 uv){
    DIR=FRAME/6;POSE=FRAME%6;pose();SQUARE=DIR%4==2&&POSE>3;if(SQUARE)square();
    FOC=1e3;vec3 f=vec3(0,-IN,UP),u=vec3(0,UP,IN),r=vec3(1,0,0);
    vec2 s=uv/PIX+vec2(0,12);                    // the soles stand on the anchor
    vec3 ro=r*s.x+u*s.y-f*40.;
    ARMED=true;float t=march(ro,f,5.,80.);
    if(t>0.){
        vec3 p=ro+f*t;
        int m=M;vec3 q=Q,v=I(p-P);
        // From behind, the light runs down the split in the back of the coat.
        float slit=DIR==2&&!SQUARE&&v.x<0.&&v.y<.8?step(abs(v.z-I(tail).z*sat(-v.y*.3)),.55-.22*v.y):0.;
        INK=m==FACE?step(-.5,q.x)*step(-1.1,q.y)*step(q.y,1.1):m==BAND?1.:m==COAT?slit:0.;
        ID=float(m-79);DEPTH=t;RIM=m==GUN||slit>0.?0.:m==FACE?(DIR%4==0?-.9:-1.1):-1.;
        if(DIR==6&&SQUARE){                      // an edge of light on both sides of the rifle, where it lies across his coat
            vec2 a=flat2(ga),b=flat2(gb);
            INK=m==FACE?step(abs(s.x-flat2(H).x),1.55)*step(-2.,s.y-flat2(H).y):m==GUN||m==HAT?0.:step(sdSeg(s,a,b),2.05);
            if(m==FACE||INK>0.)RIM=0.;
        }
    }
    if(POSE==5){                                 // powder flash: a white heart, and three black strokes to show on snow
        vec2 a=flat2(ga),b=flat2(gb),v=normalize(b-a),q=s-b;q=vec2(dot(q,v),abs(dot(q,vec2(-v.y,v.x))));
        float d=min(sdSeg(q,vec2(5.2,0),vec2(DIR==2?5.6:DIR==6?6.8:6.3,0)),sdSeg(q,vec2(3.9,2.5),vec2(5.2,4.4)))-.78;
        if(length(q-vec2(2.4,0))<2.1){INK=1.;ID=9.;RIM=0.;}else if(d<0.){INK=t>0.?1.:0.;ID=10.;RIM=0.;}
    }
}
#include "head.glsl"
