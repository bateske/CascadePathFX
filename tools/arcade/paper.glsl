//@ picture handbill size=1100,1500 arg=0 clear=1 ss=3 ink=2.4 step=.5 quality=92
//@ picture icon size=256,256 arg=1 clear=1 ss=4 ink=6 step=.5 quality=95
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
// Everything here is seen straight on, one unit is a hundred pixels of the handbill. x right, y up,
// and the wall is z=0 with the viewer at -z. The lamp is far away, upper left.
const int SHEET=1,TACK=2,WOODEN=3,GLOW=4,RED=5;
const vec3 SUNWARD=normalize(vec3(-.62,.74,-.80));

// ---- the sheet: plain paper on four nails, cut by hand -------------------
const vec3 MID=vec3(5.42,-7.40,-.20);                 // the middle of the sheet in the picture, a little off the wall
void bill(vec3 p){
    vec3 q=p-MID;vec2 e=abs(q.xy)-vec2(5.16,7.14);
    e+=.09*(vec2(noise(vec2(q.y*.9,sign(q.x)*3.)),noise(vec2(q.x*.9,sign(q.y)*5.)))-.5)+.014*(vec2(noise(vec2(q.y*7.,q.x>0.?1.:2.)),noise(vec2(q.x*7.,q.y>0.?3.:4.)))-.5);
    put(max(max(e.x,e.y),abs(q.z)-.012)*.8,SHEET,q);
    vec3 n=vec3(abs(q.xy)-vec2(4.78,6.76),q.z+.03);n.xy=rot(hash(q.x>0.?q.y>0.?1.:2.:q.y>0.?3.:4.)*2.)*n.xy;
    put(sdBox(n,vec3(.115,.10,.05))-.035,TACK,n);
}
vec4 handbill(vec2 at){
    vec2 xy=vec2(at.x,-at.y)*.01;float t=0.;bool hit=false;vec3 p;
    for(int i=0;i<300;i++){p=vec3(xy,-1.+t);float d=map(p);if(d<.0009){hit=true;break;}t+=d;if(p.z>.02)break;}
    if(!hit)p=vec3(xy,0.);
    int m=M;vec3 n=hit?normal(p,.0012):vec3(0,0,-1);
    bool shade=false;float s=.03;for(int i=0;i<200;i++){float d=map(p+n*.012+SUNWARD*s);if(d<.002){shade=true;break;}s+=max(d,.004);if(s>1.)break;}
    EDGE=hit?float(m):0.;
    if(!hit)return shade?vec4(hex(NIGHT[1]),.5):vec4(0);
    if(m==TACK){float l=sat(dot(n,SUNWARD));return vec4(cel(IRON,(shade?.1:.25)+.75*l*l),1);}
    return vec4(under(PAPER,shade?1:3),1);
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
