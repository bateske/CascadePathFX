//@ picture handbill size=1100,1500 arg=0 clear=1 ss=3 ink=2.4 step=.5 quality=92
//@ picture icon size=256,256 arg=1 clear=1 ss=4 ink=6 step=.5 quality=95
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
// Everything here is seen straight on, one unit is a hundred pixels of the handbill. x right, y up,
// and the wall is z=0 with the viewer at -z. The lamp is far away, upper left.
const int SHEET=1,TACK=2,WOODEN=3,GLOW=4,RED=5;
const vec3 SUNWARD=normalize(vec3(-.62,.74,-.80));

// ---- the sheet ---------------------------------------------------------
// Paper that lies flat up to a line and then bends away from the wall on a circle. Every edge
// bends by an angle that changes along it and is nothing at the nails. The lines leave the
// middle of the sheet (x 9..91 %, y 7..93 %) flat, and shadows end before it.
const vec2 MID=vec2(5.42,7.40);                       // the middle of the sheet in the picture, y down
const vec4 LINE=vec4(6.74,4.69,6.71,4.74);            // where the bending may begin: top, right, bottom, left
const vec4 PAST=vec4(.50,.54,.52,.50);                // how much paper there is beyond the line
float bend(int side,float u){                         // radians, u -1..1 along the edge
    float n=noise(vec2(u*1.7+float(side)*5.3,float(side)*3.7));
    float k=side==0?mix(.5,4.4,ease(-.62,-.28,u)*ease(.86,.45,u)):side==1?mix(.7,4.2,ease(-.05,.42,u)*ease(.93,.70,u)):
            side==2?mix(.6,4.6,ease(-.88,-.50,u)*ease(.22,-.10,u)):mix(.4,4.2,ease(-.52,-.26,u)*ease(.46,.18,u));
    return max(.03,pow(sat(1.-u*u),.7)*k*(.9+.2*n));
}
float reach(int side,float x){                        // the torn edge
    float s=float(side)*17.;
    float r=PAST[side]+.15*(fbm(vec2(x*.8+s,s),3)-.5)+.07*(noise(vec2(x*4.+s,1.))-.5)+.03*(noise(vec2(x*12.+s,2.))-.5);
    float at=side==0?-2.95:side==1?-3.4:side==2?2.55:3.1;                                  // one tear in every edge
    float deep=side==1?.50:side==2?.58:.40,w=.09+.05*noise(s);
    return r-deep*sat(1.-abs(x-at-.05*noise(r*9.+x*7.))/w);
}
float sheet(vec3 p){                                  // p from the middle of the sheet, z towards the viewer
    vec4 a=vec4(p.y,p.x,-p.y,-p.x)-LINE;
    float ax=max(a.y,a.w),ay=max(a.x,a.z);
    int side=ax>ay?(a.y>a.w?1:3):(a.x>a.z?0:2);
    float v=max(ax,ay),x=ax>ay?p.y:p.x,u=x/(ax>ay?6.65:4.67);
    if(v<-.6)return abs(p.z-.02)-.012;
    float c=max(min(ax,ay),0.),L=mix(reach(side,x),.5,step(1e-4,c)*ease(.22,.0,abs(ax-ay)))-.9*c*c,r=PAST[side]/bend(side,u),end=max(L,.02)/r;
    vec2 q=vec2(v,p.z-.02-r);                         // from the middle of the circle
    float an=atan(q.x,-q.y),flat_=length(vec2(max(v,0.),p.z-.02));if(an<-.6)an+=TAU;
    vec2 e=r*vec2(sin(end),-cos(end));
    float d=an>0.&&an<end?abs(length(q)-r):min(length(q-e),flat_);
    return min(d,flat_)-.012;
}
void bill(vec3 p){
    vec3 q=vec3(p.x-MID.x,p.y+MID.y,-p.z);
    float d=sheet(q);put(d*.62,SHEET,q);
    vec3 n=vec3(abs(q.xy)-vec2(4.78,6.80),q.z-.05);
    n.xy+=.10*(hash2(sign(q.xy)+3.)-.5);n.xy=rot(hash(q.x>0.?q.y>0.?1.:2.:q.y>0.?3.:4.)*2.)*n.xy;
    put(max(sdBox(n,vec3(.115,.10,.05))-.035,-9.),TACK,n);
}
vec4 handbill(vec2 at){
    vec2 xy=vec2(at.x,-at.y)*.01;float t=0.;bool hit=false;vec3 p;
    for(int i=0;i<300;i++){p=vec3(xy,-2.2+t);float d=map(p);if(d<.0009){hit=true;break;}t+=d;if(p.z>.02)break;}
    if(!hit){
        p=vec3(xy,0.);float s=.03;bool shade=false;
        for(int i=0;i<200;i++){float d=map(p+SUNWARD*s);if(d<.002){shade=true;break;}s+=max(d,.004);if(s>3.)break;}
        EDGE=0.;return shade?vec4(hex(NIGHT[1]),.5):vec4(0);
    }
    int m=M;vec3 q=Q,n=normal(p,.0012);
    float shade=0.,s=.03;for(int i=0;i<200;i++){float d=map(p+n*.012+SUNWARD*s);if(d<.002){shade=1.;break;}s+=max(d,.004);if(s>3.)break;}
    EDGE=1.;
    if(m==TACK){float l=sat(dot(n,SUNWARD));EDGE=2.;return vec4(cel(IRON,(shade>0.?.1:.25)+.75*l*l),1);}
    // Beyond the line the paper is bent. Where it has turned over we see its back.
    EDGE=1.+5.5*q.z;
    float light=dot(n,SUNWARD)+SUNWARD.z;                 // 0 on the flat
    vec4 e=vec4(LINE.x-q.y,LINE.y-q.x,LINE.z+q.y,LINE.w+q.x)+PAST;float rim=min(min(e.x,e.y),min(e.z,e.w));
    int k=light<-.42?1:light<-.13?2:light>.13?4:3;
    if(k==3&&fbm(q.xy*vec2(1.1,1.3)+4.,4)>.44+.75*max(rim-.06,0.)*ease(.0,.9,rim))k=2;
    if(shade>0.)k=min(k,2)-1;
    return vec4(under(PAPER,k),1);
}

// ---- the tab icon ------------------------------------------------------
// Two units across, few and large shapes: at 16 pixels an eighth of a unit is one pixel.
const float LEAF=.68;                  // a batwing door, from its hinge at x=0
float leaf(vec2 q){float t=q.x/LEAF,top=.10+.42*(1.-t)*(1.-t);return max(max(-q.x,q.x-LEAF),max(q.y-top,-.62-q.y));}
void icon(vec3 p){                     // the batwing doors with the light behind them
    float x=.80-abs(p.x),d=leaf(vec2(x,p.y));
    put(max(d,abs(p.z+.1)-.05),WOODEN,vec3(x,p.y,d));
    put(sdBox(vec3(abs(p.x)-.88,p.y+.02,p.z),vec3(.09,.94,.2)),RED,p);put(sdBox(p-vec3(0,.84,-.1),vec3(.97,.12,.2)),RED,p);
    put(.3-p.z,GLOW,p);
}
vec4 tab(vec2 at){
    vec2 uv=(at-128.)/124.;vec3 p;float t=0.;bool hit=false;
    for(int i=0;i<200;i++){p=vec3(uv.x,-uv.y,-2.+t);float d=map(p);if(d<.001){hit=true;break;}t+=d*.8;if(t>4.)break;}
    if(!hit)return vec4(0);
    int m=M;vec3 q=Q,n=normal(p,.002);float l=dot(n,SUNWARD);EDGE=float(m)*2.;
    if(m==GLOW){if(abs(uv.x)>.95||uv.y>.92||uv.y<-.8){EDGE=0.;return vec4(0);}return vec4(uv.y>.66?FIRE:FLAME,1);}
    if(m==RED)return vec4(cel(BARN,.24+.7*sat(l)),1);
    int k=q.x<.12?3:2;if(q.z<-.11){k=fract((q.y+.62)/.24)>.62?0:2;EDGE+=1.;}      // the slats
    return vec4(under(PINE,k),1);
}
void scene(vec3 p){if(ARG==0)bill(p);else icon(p);}
vec4 paint(vec2 at){return ARG==0?handbill(at):tab(at);}
