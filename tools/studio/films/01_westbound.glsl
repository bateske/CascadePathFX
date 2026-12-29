// WESTBOUND. The morning they left.
//@ shot 3.3 sharp=.6 hold=.05 key=.8,.6
//@ shot 2.7 sharp=.8 hold=.05 key=.7,.7
//@ shot 3.9 sharp=.8 hold=.05 key=0,1
//@ shot 4.6 sharp=.8 hold=.05 key=0,1
//
// 0  Before sunrise. Jonah, looking back the way he will not come again. The first edge of
//    the sun draws him in one line from the crown of his hat to the point of his beard,
//    then comes round his cheek like a tide. He opens his eyes under the brim, and lifts them.
// 1  The disc of the sun is the hub of a wheel. It strains and turns. A wildflower stands
//    in its way, and a small hand gets there first.
// 2  Under the hoops, looking out of the back of the wagon. Somebody has been left behind.
//    She waves. Ida, with the flower, waves back.
// 3  Mother and daughter hand in hand against the sun, and we fall back until there is the
//    whole outfit, and nothing else in the world.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "faces.glsl"
const int GROUND=90,PETAL=93,STEM=94,HEART=95,BEARD=96;
const vec2 SUNA=vec2(.74,.128);            // where the sun ends, and where the hub begins
const float SUNR=.115;
float X;Face F;float TURN;
vec2 turn(vec2 p,float a){float c=cos(a),s=sin(a);return vec2(c*p.x+s*p.y,c*p.y-s*p.x);}      // y down: + tips the drawing clockwise

// ---- 0: Jonah --------------------------------------------------------------
// He faces the sun, so he is the library's Jonah seen in a mirror. h is the place on his
// head: x to the nose, y up, z towards us. The shadows are cut on the head itself, so
// they stay where they were carved while he breathes and lifts his face.
float DAWN;                                                  // how far round him the light has come, radians
const vec3 NAPE=vec3(-.28,-1.05,0);
const vec2 TIP=vec2(1.06,-1.72);                             // where the beard comes to its point
vec3 headOf(vec3 p){p.x=-p.x;return fcHead(faceTurn(p,TURN),F,NAPE);}
// One cut of the knife along a curve, w at its widest, drawn out to nothing at both ends.
// fat 0 is thickest in the middle, below that near a, above it near c. Negative inside.
float stroke(vec2 p,vec2 a,vec2 b,vec2 c,float w,float fat){
    float d=9.,r=0.;vec2 u=a;
    for(int i=1;i<=12;i++){
        float t=float(i)/12.,s=w*pow(max(sin(PI*pow(t,exp2(-fat))),0.),.7);vec2 v=mix(mix(a,b,t),mix(b,c,t),t);
        d=min(d,sdLimb(p,u,v,r,s));u=v;r=s;
    }
    return d;
}
// A man's whole beard: down from the ear, round the jaw, out over the chin and to a point.
float beard(vec3 h){
    vec3 a=fcMir(h,.004);
    float d=sdLimb(a,vec3(-.02,-.12,.68),vec3(.14,-.74,.58),.05,.12);
    d=smin(d,sdLimb(a,vec3(.14,-.76,.54),vec3(.72,-1.14,.18),.13,.30),.2);
    d=smin(d,sdBez(h,vec3(.80,-1.02,0.),vec3(1.26,-1.26,0.),vec3(TIP.x-.04,TIP.y+.02,0.),.35,.04),.16);
    return (d+.02*sin(h.y*13.+1.))*.8;
}
void jonahEast(vec3 p){
    vec3 q=p;q.x=-q.x;q=faceTurn(q,TURN);jonah(q,F);
    if(length(q-vec3(.5,-.9,0))<1.6)put(beard(fcHead(q,F,NAPE)),BEARD,q);
}
float jonahInk(vec3 l,vec3 p){
    vec3 h=headOf(p);int m=M;
    if(h.z>0.&&h.y>-.2&&h.y<.2&&h.x>.35){                    // the eye, awake in the dark under the brim
        vec2 e=vec2(h.x-.70,h.y+.02);
        float open=1.-F.lid,k=1.-pow(abs(e.x-.01)/.22,2.);
        if(e.y<(.085+.20*F.gaze.y)*k*open-.05*F.lid&&e.y>-.060*k-.02)
            return step(.080,length((e-vec2(.095+.4*F.gaze.x,.01+.25*F.gaze.y))*vec2(1.1,1.)));
    }
    float az=atan(h.z*1.1,h.x+.15)+.16*sin(h.y*2.6+.6);      // the edge of the light, bent to the cheek
    if(az>DAWN)return 0.;
    vec3 s=normal(p,m==FSKIN?.05:.02);float k=dot(s,l);
    if(m==FFELT)return Q.y<.24||length(Q.xz/vec2(.97,.83))>1.03?0.:step(.34,k+.10*(Q.y-.6));
    if(m==BEARD||m==FHAIR&&h.y<-.35||m==FSKIN&&h.y<-.50&&h.x>.45){
        vec2 q=h.xy;float k=sat((-.62-q.y)/1.10);            // where the light leaves it: one line from the ear to the point
        if(q.x<.30+.85*pow(k,1.15)-.10*sin(PI*k))return 0.;
        float d=stroke(q,vec2(1.12,-.71),vec2(.92,-.69),vec2(.70,-.88),.062,-.5);           // his mouth, under the moustache
        d=min(d,stroke(q,vec2(.50,-.80),vec2(.74,-1.24),vec2(1.10,-1.72),.056,-.3));        // and two cuts of the comb
        d=min(d,stroke(q,vec2(.86,-1.04),vec2(1.02,-1.32),vec2(1.12,-1.86),.050,-.3));
        return step(0.,d);
    }
    if(m==FSKIN){
        float brim=-.13-.08*exp(-pow((h.x-.68)/.22,2.))+.10*smoothstep(.5,-.1,h.x);
        return h.y>brim||h.x<.10||h.y<mix(-.56,-.98,smoothstep(.05,.80,h.x))?0.:step(.16,k);
    }
    if(m==FHAIR)return h.y>-.15||h.x<.3?0.:step(.42,k);
    // one fold of his neckerchief behind the beard
    if(m==FSCARF||m==FCLOTH&&Q.y>-1.6)return step(abs(Q.y+1.42+.30*Q.x+.14*Q.x*Q.x),.085*sqrt(sat((1.75-az)*1.2)));
    return 0.;
}

// ---- 1: a child's hand, a wildflower ------------------------------------
// Drawn on the picture plane in pixels, x right and y down, the stem between her fingers at the
// origin. grip 0 is an open hand reaching, 1 a fist. Returns ink, or -1 where there is no hand.
float grab(vec2 p,float grip){
    float ink=-1.;
    // a white cuff, a dark gap, and the wrist
    float d=min(sdLimb(p,vec2(-26.,6.5),vec2(-52.,17.),5.2,9.5),length(p-vec2(-25.5,3.2))-3.0);d=min(d,length(p-vec2(-24.4,9.6))-2.8);
    if(d<1.6)ink=step(d,0.);
    d=smin(sdBox(turn(p-vec2(-10.,.4),-.12),vec2(2.2,4.4))-3.2,sdLimb(p,vec2(-13.,2.),vec2(-20.6,5.0),4.2,3.3),3.);
    if(d<1.6)ink=step(d,0.);
    for(int i=3;i>=0;i--){                                  // little finger first, so the others lie on it
        float f=float(i),q=sin(f*1.15+.35);
        vec2 k=vec2(-7.4+.6*q,-5.8+4.35*f);
        float len=mix(8.2+2.*q,5.4+1.5*q,grip),a=mix(-.40+.27*f,-.06+.05*f,grip),r=1.85-.10*f;
        vec2 m=k+len*.55*vec2(cos(a),sin(a)),e=m+len*.45*vec2(cos(a+.34*(1.-grip)),sin(a+.34*(1.-grip)));
        d=min(sdLimb(p,k,m,r,r),sdLimb(p,m,e,r,r-.15));
        if(d<0.)ink=1.;else if(d<1.25&&p.x>k.x+mix(1.5,3.2,grip))ink=0.;
    }
    // the thumb comes down over the stem last
    vec2 k=vec2(-10.4,-4.0),m=mix(vec2(-8.4,-11.2),vec2(-6.4,-9.4),grip),e=mix(vec2(-3.8,-15.4),vec2(.9,-8.6),grip);
    d=min(sdLimb(p,k,m,2.9,2.2),sdLimb(p,m,e,2.2,1.75));
    if(d<0.)ink=1.;else if(d<1.25&&p.x>m.x+1.)ink=0.;
    return ink;
}
void daisy(vec3 p,vec3 root,vec3 top,vec3 face,float r){
    if(length(p-(root+top)*.5)>length(top-root)*.5+r*1.6){put(length(p-(root+top)*.5)-length(top-root)*.5-r*1.4,STEM,p);return;}
    put(sdBez(p,root,vec3(root.x,mix(root.y,top.y,.7),root.z),top,max(.0125,.55*PEOPLE_PX),max(.0105,.5*PEOPLE_PX)),STEM,p);
    face=normalize(face);vec3 u=normalize(cross(vec3(0,1,.01),face)),v=cross(face,u),q=p-top;
    q=vec3(dot(q,u),dot(q,v),dot(q,face));
    float k=TAU/8.,g=atan(q.y,q.x)/k+.2,c=(fract(g)-.5)*k,n=hash(floor(g)+3.),l=length(q.xy);
    vec2 e=l*vec2(cos(c),sin(c));
    float pe=length(vec2(max(abs(e.x-r*.62)-r*(.24+.10*n),0.),e.y))-r*.175;
    put(max(pe,abs(q.z+.25*l*l/r)-.007)*.7,PETAL,q);
    put(sdEll(q-vec3(0,0,r*.06),vec3(r*.29,r*.29,r*.2)),HEART,q);
}
vec3 ROOT,TOP;

float crest(float x){return .42*sin(x*.23+3.73)+.06*sin(x*1.3)+.035*noise(x*2.6)-.10;}

// ---- the set -----------------------------------------------------------
void scene(vec3 p){
    if(SHOT==0){jonahEast(p);return;}
    if(SHOT==1){
        put((p.y+.02-.05*noise(p.xz*vec2(1.6,2.5)+3.)-.02*noise(p.xz*7.))*.9,GROUND,p);
        heroWheel(p-vec3(X,0,0),PI*.5-X/.74,0.,0.);
        daisy(p,ROOT,TOP,vec3(.35,.25,-1.),.112);
        return;
    }
    if(SHOT==2){
        return;
    }
    // 3: the ridge, and everyone on it
    put((p.y-crest(p.x)+.05*max(p.z-.9,0.)*max(p.z-.9,0.))*.8,GROUND,p);
    vec3 q=p-vec3(-X-4.1,crest(-X-4.1),0);q.x=-q.x;
    wagonFar(q,X,wagonSway(X),1.);
    teamAndTongue(q,X,1);
    company(p);
    vec3 h=outof(CAST[1],handL(CAST[1]));
    daisy(p,h-vec3(-.03,.12,0),h+vec3(-.05,.25+2.6*max(PEOPLE_PX-.045,0.),-.02),vec3(-.1,.1,-1.),max(.15,1.75*PEOPLE_PX));
}
void jonahAtDawn(vec2 uv){
    F=face();TURN=.20;
    uv+=shake(.004,.8);
    F.breath=.5+.5*sin(T*2.1);
    F.lid=max(1.-glide(1.45,1.75,T),blink(T,2.02));          // eyes shut in the first warmth
    F.gaze=vec2(-.12+.17*glide(2.28,2.55,T),-.12+.30*glide(2.28,2.6,T));
    F.pitch=-.05+.09*glide(2.35,3.3,T);
    DAWN=mix(-.4,1.75,ease(1.0,2.1,T));
    float z=ease(U);
    vec3 l=normalize(vec3(.711,.12,-.703)),at=vec3(.45,mix(-.22,-.31,z),0);
    Cam c=lens(at+vec3(0,0.,-9.),at,mix(2.62,2.95,z));
    vec3 rd=ray(c,uv);
    float ridge=-.30+.05*sin(uv.x*4.+1.)+.03*noise(uv.x*9.);
    INK=disc(uv,vec2(SUNA.x,mix(-.50,SUNA.y,ease(-.3,3.4,T))),SUNR)*step(ridge,uv.y);
    float t=march(c.ro,rd,3.,14.);
    if(t>0.){
        vec3 p=c.ro+rd*t;
        ID=1.;DEPTH=t;INK=jonahInk(l,p);
        // the line runs down him as the sun clears the hill
        RIM=M==FCLOTH||p.x<-.2?0.:2.*step(mix(1.7,-2.2,ease(-.12,1.1,T)),p.y+.15*p.x);
    }
}
void wheel(vec2 uv){
    float go=max(T-.42,0.);
    X=.035*bump(.05,.35,.42,.75,T)-.275*go*go*step(0.,go);
    X=max(X,-2.2);
    uv+=shake(.003+.004*ease(.5,1.5,T),4.);
    // hand and flower. She reaches, closes, holds on for six frames, and it comes away
    float reach=glide(.50,1.12,T),grip=ease(1.08,1.22,T),pull=ease(1.42,2.40,T);
    vec3 base=vec3(-1.17,.0,-.10),stem=base+vec3(-.01,.275,-.01),G=mix(stem+vec3(-1.15,.16,0.),stem,reach)+vec3(0,.05*sin(PI*reach),0);
    ROOT=base;TOP=base+vec3(-.03+.012*sin(T*2.3),.66,0);
    float tug=.035*bump(1.30,1.38,1.42,1.50,T);
    G+=vec3(-2.5,.40,0.)*pull+vec3(-tug,tug+.10*sin(PI*sat(pull)),0);
    if(T>1.22){vec3 d=G-stem;ROOT+=d*step(1.42,T)+vec3(.02,.0,0)*ease(1.42,1.66,T);TOP+=d+vec3(.12*sin(pull*PI)+.05*sin((T-1.22)*14.)*exp(-(T-1.22)*3.),0,0);}
    Cam c;c.foc=1.6;
    // hub at SUNA, .9 uv to the metre
    float D0=1.6/.90;
    vec3 ta=vec3(.104-SUNA.x/.90,.792-SUNA.y/.90,0);
    ta.x=mix(ta.x,X,ease(1.15,2.75,T));
    c=lens(ta+vec3(0,-.02,-D0),ta,1.6);
    vec3 l=normalize(vec3(.52,.50,-.75)),rd=ray(c,uv);
    float t=march(c.ro,rd,.2,30.);INK=0.;
    if(t>0.){
        vec3 p=c.ro+rd*t;float px=footprint(t);vec3 n=normal(p,max(.0015,px*.1));DEPTH=t;
        float sh=shadow(p+n*.006,l,.015,4.,20.);
        if(M==GROUND){INK=sh*step(p.z,1.1)*step(-.92,p.x)*step(.46,noise(p.xz*vec2(.8,1.3)+vec2(7.,3.))+.35*step(p.z,-.35));ID=1.;}
        else if(M==PETAL){INK=1.;ID=7.;}
        else if(M==HEART){INK=0.;ID=7.;}
        else if(M==STEM){INK=1.;ID=8.;}
        else{
            INK=paintWagon(n,rd,l,sh,px,.05);ID=2.;
            float h=length(p.xy-vec2(X,.74));                 // the axle box is a small sun
            if(h<.128&&p.z<-.1)INK=h<.098?1.:h<.118?0.:INK;
        }
    }
    vec3 bloom=toScreen(c,TOP);                              // the rim must not swallow the petals
    if((t<0.||M!=PETAL&&M!=HEART&&M!=STEM)&&length(uv-bloom.xy)<.142*1.6/bloom.z)INK=0.;
    vec2 g=(uv-toScreen(c,G).xy)/PIX;float k=grab(vec2(g.x-2.6*grip,-g.y),grip);
    if(k>=0.)INK=k;
}
// ---- 2: what we leave ---------------------------------------------------
// Three shapes: the black mouth of the cover, a white morning, and a child cut out of it.
// All of it is drawn on the picture plane in pixels, x right and y down, with a scalpel.
// CUT holds closed outlines. The curve runs through every point; a point given twice is a corner.
const vec2 CUT[62]=vec2[62](
    // Ida's head from the side, looking out. Origin at the pit of her neck. 0..25
    vec2(-1.5,-27.4),vec2(-7.2,-26.0),vec2(-10.6,-22.4),vec2(-11.2,-18.4),vec2(-10.2,-15.6),vec2(-12.4,-13.9),vec2(-14.2,-12.3),vec2(-12.8,-11.1),vec2(-10.9,-10.8),
    vec2(-12.2,-9.4),vec2(-11.4,-8.5),vec2(-10.4,-8.2),vec2(-11.5,-7.0),vec2(-10.0,-5.8),vec2(-10.7,-4.0),vec2(-9.0,-2.4),vec2(-6.0,-2.7),vec2(-3.2,-4.0),vec2(-2.6,-1.0),vec2(-3.2,3.),
    vec2(4.0,3.),vec2(3.4,-2.4),vec2(5.6,-7.0),vec2(9.4,-13.6),vec2(9.2,-20.6),vec2(4.8,-26.0),
    // her frock, from the collar down over the tailboard. 26..38
    vec2(-3.4,-.2),vec2(-6.4,2.4),vec2(-7.6,7.),vec2(-8.4,12.),vec2(-12.,19.),vec2(-15.,30.),vec2(17.,30.),vec2(14.,20.),vec2(10.6,13.),vec2(9.8,7.),vec2(8.2,2.6),vec2(4.4,-.4),vec2(.0,.6),
    // the one who stays, twenty tall, soles on y=0. 39..61
    vec2(-.6,-20.),vec2(-2.4,-18.6),vec2(-2.3,-16.4),vec2(-1.2,-15.),vec2(-3.4,-13.6),vec2(-4.0,-10.6),vec2(-3.0,-8.6),vec2(-4.4,-4.),vec2(-5.6,.2),vec2(-5.6,.2),vec2(5.6,.2),vec2(5.6,.2),vec2(4.4,-4.),vec2(2.8,-8.6),vec2(3.4,-12.),
    vec2(2.4,-14.),vec2(1.2,-15.2),vec2(1.9,-16.4),vec2(3.3,-16.8),vec2(4.0,-18.2),vec2(3.0,-19.5),vec2(1.7,-19.0),vec2(.8,-19.9));
bool cut(vec2 p,int a,int b){                             // Catmull-Rom, closed, even-odd
    bool in_=false;int n=b-a;vec2 u=CUT[a];
    for(int i=0;i<n;i++){
        vec2 p0=CUT[a+(i+n-1)%n],p1=CUT[a+i],p2=CUT[a+(i+1)%n],p3=CUT[a+(i+2)%n];
        for(int k=1;k<=6;k++){
            float t=float(k)/6.;
            vec2 v=p1+.5*t*(p2-p0+t*(2.*p0-5.*p1+4.*p2-p3+t*(3.*(p1-p2)+p3-p0)));
            if((u.y>p.y)!=(v.y>p.y)&&p.x<(v.x-u.x)*(p.y-u.y)/(v.y-u.y)+u.x)in_=!in_;
            u=v;
        }
    }
    return in_;
}
float limb(vec2 p,vec2 a,vec2 b,vec2 c,float ra,float rc){return sdBez(vec3(p,0),vec3(a,0),vec3(b,0),vec3(c,0),ra,rc);}
// The one who stays, h pixels tall. She has a kerchief in her hand, and it is late.
bool granny(vec2 p,float h){
    float k=h/20.,m=.85/k,a=.18+.50*sin(T*4.4),b=a+.55*cos(T*4.4);
    p/=k;
    if(cut(p,39,62))return true;
    vec2 s=vec2(2.4,-12.4),e=s+vec2(4.6,-3.6),w=e+5.6*vec2(sin(a),-cos(a)),c=w+4.4*vec2(sin(b+.5),-cos(b+.5));
    return min(min(sdLimb(p,s,e,max(1.35,m),max(1.1,m)),sdLimb(p,e,w,max(1.1,m),max(.9,m))),sdLimb(p,w,c,max(.7,m),max(1.7,m*1.15)))<0.;
}
// Ida at the tailboard, p from the pit of her neck. up brings the flower to the light, wv is the wave.
bool idaBack(vec2 p,float up,float wv,float bow){
    float br=.35*sin(T*1.9),sw=sin(T*2.1-.9);
    if(cut(p-vec2(0.,br),26,39))return true;
    vec2 h=turn(p-vec2(0.,br*1.3),.05*up-.24*bow);           // her chin goes up with the flower, and down with it
    if(cut(h,0,26))return true;
    // one plait, tied with a ribbon, standing off behind her
    vec2 A=vec2(7.6,-12.4),B=vec2(14.4,-13.4),C=vec2(15.0+.7*sw,-5.0+.3*sw);
    float d=limb(h,A,B,C,3.1,2.3)+.55*cos(length(h-A)*1.62);
    d=min(d,sdLimb(h,C+vec2(.1,.9),C+vec2(1.2+.6*sw,4.6),.9,2.1));
    // the near arm: a puffed sleeve, a thin wrist, a fist round the stem
    vec2 s=vec2(-3.6,5.2+br),g=mix(vec2(-19.,3.4+1.4*bow),vec2(-23.6+2.5*wv,-3.6-.7*abs(wv)),up)+vec2(-2.,.6)*sin(PI*up),e=mix(vec2(-12.,9.4),vec2(-14.2,7.4),up);
    d=min(d,length((p-s-vec2(-.4,.2-1.2*up))*vec2(1.,.92))-4.9);
    d=min(d,min(sdLimb(p,s,e,2.9,2.0),sdLimb(p,e,g,1.9,1.45)));
    d=min(d,sdBox(turn(p-g,-.2*wv),vec2(.9,1.2))-1.35);
    float late=sin((T-1.72)*4.6)*ease(1.5,2.0,T)*(1.-bow);
    vec2 dir=turn(vec2(0.,-1.),mix(.34,.21,up)-.30*late+.16*sin(PI*up)+.20*bow),t=g+dir*14.5;
    d=min(d,sdLimb(p,g-dir*5.,t,.85,.75));
    vec2 f=turn(p-t,.1-.2*late);float r=length(f),kk=TAU/8.,cc=(fract(atan(f.y,f.x)/kk+.2)-.5)*kk;
    if(r<1.75)return false;                                  // the light comes through the heart of it
    return min(d,length(vec2(max(abs(r*cos(cc)-4.6)-1.8,0.),r*sin(cc)))-1.30)<0.||r<2.7;
}
void goodbye(vec2 uv){
    vec2 P=vec2(uv.x/PIX+64.,32.-uv.y/PIX);
    float V=glide(-.9,5.0,T);                             // how far home has gone
    // -- the world outside. The wagon rocks, so it swings in the hole. We ride with the wagon
    float tilt=.030*sin(T*2.3)+.008*sin(T*5.1);
    vec2 w=turn(P-vec2(62.,40.),tilt)+vec2(62.,40.+.9*sin(T*3.1)+.35*sin(T*7.3));
    float h=mix(19.,8.2,pow(V,.62));                      // she gets small
    vec2 at=vec2(mix(32.,38.5,V),48.6);
    float hz=at.y+.7*sin((w.x-at.x)*.075)+.0004*(w.x-at.x)*(w.x-at.x);
    INK=1.;
    if(w.y>hz)INK=0.;
    if(granny(w-at-vec2(0.,.3),h))INK=0.;
    // -- Ida, and the flower
    float up=glide(.45,1.40,T)*(1.-glide(2.95,3.85,T)),bow=glide(3.0,3.95,T),wv=sin((T-1.5)*4.6)*ease(1.3,1.8,T)*(1.-bow);
    vec2 v=(P-vec2(90.,46.))/1.05;
    if(idaBack(v,up,wv,bow))INK=0.;
    // -- the end of the cover, drawn up on its string into soft black folds
    vec2 o=(P-vec2(63.5,38.5))/vec2(53.,30.8);
    float r=pow(pow(abs(o.x),2.4)+pow(abs(o.y),2.4),1./2.4),th=atan(o.x,-o.y);    // 0 overhead, + to the right
    float ph=(41.*th+5.5*sin(th*2.))/12.5+.14*sin(th*3.+1.3)+.1,f=abs(fract(ph)-.5)*2.;   // 1 where the string bites
    if((r-1.)*length(P-vec2(63.5,38.5))/r>-3.1*pow(max(1.-f*f,0.),.6))INK=0.;
    // -- one hoop, with the morning in the cloth beyond it
    o=(P-vec2(63.5,49.))/vec2(62.,46.5);r=pow(pow(abs(o.x),2.3)+pow(max(-o.y,0.),2.3),1./2.3);
    if(o.y<0.&&abs(r-1.)<.040*sqrt(sat(1.15+o.y*.2-.0*o.x))*sat(-o.y*3.))INK=1.;
    // -- the tailboard
    if(P.y>55.2+.6*sin(P.x*.05+1.))INK=0.;
}
// A bar of cloud lying across the sun, thick in the middle, drawn out to nothing.
bool bar(vec2 p,vec2 at,float len,float h,float seed){
    vec2 q=p-at;float u=q.x/len;if(abs(u)>1.)return false;
    float t=(1.-u*u);t*=.55+.9*noise(q.x*8.+seed*7.);
    return q.y>-h*t*.6&&q.y<h*t;
}
// ---- 3: westbound -------------------------------------------------------
vec3 on(float x,float z){return vec3(x,crest(x)-.02,z);}
void sunrise(vec2 uv){
    X=T*1.05;
    float e=glide(1.1,5.0,T),D0=5.7*pow(5.15,e);
    uv+=shake(.004*(1.-.6*e),.9);
    float cx=-X+1.35-.415*D0/2.2;                         // they stay by the edge of the sun while the rest comes in
    Cam c=lens(vec3(cx,mix(.40,3.6,e),-D0),vec3(cx,mix(1.05+crest(cx)*.6,4.55,e),0),2.2);
    vec3 rd=ray(c,uv);
    wgPx=bsPx=PEOPLE_PX=footprint(D0);
    INK=disc(uv,vec2(-.02,mix(-.10,-.035,U)),mix(.515,.60,e));
    if(bar(uv,vec2(.44+.02*T,.20),.36,.046,1.)||bar(uv,vec2(-.50+.014*T,.29),.30,.036,4.))INK=0.;
    {   // grass on the ridge
        vec2 w=vec2(cx,mix(1.05+crest(cx)*.6,4.55,e))+uv*D0/2.2;float g=crest(w.x);
        for(int j=-2;j<=2;j++){
            float i=floor(w.x/.16)+float(j),h=hash(i+3.),n=smoothstep(.52,.72,noise(i*.27+2.));
            float H=(.16+.36*h)*n,y=(w.y-g+.04)/max(H,.01),x0=(i+.5+.5*(h-.5))*.16+(.20*(hash(i*1.7)-.30)+.05*sin(T*2.2+i*.4))*y*y;
            if(H>.08&&y<1.&&abs(w.x-x0)<.045*(1.-y*y))INK=0.;
        }
    }
    CASTN=3;
    float gap=mix(.84,1.12,e);vec3 hold=on(-X+gap*.5,.14)+vec3(.02*sin(T*4.),.93+.02*sin(T*8.2),0.);
    Pose a=poseWalk(gait(WHO_ADA,X,.58)+.3,.58),i=poseWalk(gait(WHO_IDA,X,.66)+.55,.66);
    // "Look what I found." She holds it up to be seen, and her mother stoops to see it.
    float show=glide(-.7,.35,T),fond=glide(.30,1.05,T)*(1.-glide(2.4,3.2,T));
    a.look+=vec3(.25,-.50,.10)*fond;a.lean+=.10*fond;
    i.look+=vec3(-.15,.48,-.08)*show*(1.-glide(2.5,3.4,T));i.hip.y+=.05*show*abs(sin(T*4.6));
    i.hl=vec4(mix(vec3(.22,-.22+.03*sin(T*7.),-.02),vec3(.26,.34+.02*sin(T*9.),.0),show),0);
    CAST[0]=stage(WHO_ADA,a,on(-X+.10,0.),PI);
    CAST[1]=stage(WHO_IDA,i,on(-X+gap,.05),PI);
    CAST[0]=stage(WHO_ADA,doReach(a,vec4(into(CAST[0],hold),1),false),on(-X+.10,0.),PI);
    CAST[1]=stage(WHO_IDA,doReach(i,vec4(into(CAST[1],hold),1),false),on(-X+gap,.05),PI);
    CAST[2]=stage(WHO_JONAH,poseWalk(gait(WHO_JONAH,X,.70),.70),on(-X-10.2,0.),PI);
    float t=march(c.ro,rd,D0*.6,D0*1.8);
    if(t>0.){
        INK=0.;ID=1.;DEPTH=t;
        if(M<10){vec3 p=c.ro+rd*t,n=normal(p,.03),l=normalize(vec3(.05,.085,1.));wgThru=1.3;
            INK=paintWagon(n,rd,l,shadow(p+n*.02,l,.1,6.,18.),footprint(t),0.);ID=2.;RIM=-1.;}
    }
}
void shoot(vec2 uv){
    if(SHOT==3){sunrise(uv);return;}
    if(SHOT==2){goodbye(uv);return;}
    if(SHOT==0)jonahAtDawn(uv);
    else if(SHOT==1)wheel(uv);
}
#include "head.glsl"
