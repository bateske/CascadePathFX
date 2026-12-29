// The Columbia from the raft, and a cutaway of the evening lake.
//@ loop field-river frames=128 size=128,48 fps=31.25 sharp=.7 hold=.04
//@ loop field-lake frames=256 size=128,48 fps=31.25 sharp=.7 hold=.06
#include "core.glsl"
#include "march.glsl"
// The river in metres, exactly as the game lays rocks on it: the lens is 3 m up,
// 64 pixels of focal length, the horizon on row 12. Two depth units are .4267 m.
const float RUN=54.6133,HIGH=3.,HZ=.1875;
float FLOW;
float wrapN(float i,float n,float s){return hash(vec2(mod(i,n)+3.,s));}
// Smooth noise round a ring of n cells.
float ring(float x,float n,float s){float i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(wrapN(i,n,s),wrapN(i+1.,n,s),f);}
float bank(float z){return 5.9+.0036*z*z;}
// Basalt headlands, one behind another. Each is a stand of columns that broke
// off at different heights, higher the further back from the water.
const float HEADS=12.,PIPE=1.05;
void scene(vec3 p){
    float s=p.x<0.?0.:1.,x=abs(p.x)-bank(p.z),zw=p.z+FLOW;
    float c=zw/RUN*HEADS+s*.41,d=1e3;vec3 q=vec3(0);
    for(int j=-1;j<=1;j++){
        float i=floor(c)+float(j),r=wrapN(i,HEADS,7.+s);r=mod(i,2.)<.5?.22*r:.85+.35*r;   // one stands out, the next hangs back
        float e=wrapN(i,HEADS,19.+s),w=RUN/HEADS;
        float mid=(i+.5-s*.41+.25*(e-.5))*w,out_=x-3.*r;
        float k=max(floor(out_/PIPE),0.);
        float h=3.4+2.4*e+k*(1.9+1.2*r)+1.2*wrapN(k+i*13.,997.,s);
        vec2 b=vec2(max(-out_,abs(zw-mid)-w*(.34+.14*e)),p.y-h);
        float g=min(max(b.x,b.y),0.)+length(max(b,0.));
        if(g<d){d=g;q=vec3(out_,h-p.y,i);}
    }
    put(d*.6,90,q);
    put(max(3.9-x,p.y-6.-2.2*(x-3.9))*.4,91,vec3(0));      // the plateau behind them
}
// Mount Hood, inked on a pale sky. q in pixels from the summit, y down. Snow on
// the side that faces the light, the rest in its own shadow.
float hood(vec2 q){
    float a=abs(q.x),h=q.x<0.?.78*a-.0125*a*a:.86*a-.015*a*a;
    h+=.5*sin(q.x*.9+1.)*sat(a*.2);
    if(q.y<h)return 1.;                                              // sky
    float rib=1.2+q.y*.34+1.5*sin(q.y*1.15+.6);                       // the ridge that parts light from dark
    float ice=step(1.25,q.y-h)*step(q.x,rib);
    float cut=abs(q.x+3.4+.75*(q.y-4.))-.18*(q.y-3.2);                // one gully, widening downhill
    if(q.y>3.4&&cut<.35)ice=0.;
    cut=abs(q.x-7.5-1.1*(q.y-5.))-.9;if(q.y>4.6&&cut<0.)ice=1.;        // and one snowfield caught beyond it
    return ice*step(q.y,8.2+.8*sin(q.x*.7));
}
// White water, drawn as strokes that lie on the river and ride down on us.
// s: pixels from the vanishing point, y down. p: where that is on the river.
const float LANES[5]=float[5](-.80,.36,-.30,.86,.04);
float water(vec2 s,vec3 p){
    // The far reach holds the whole sky.
    if(s.y<4.3+.5*sin(s.x*.21+TAU*U)+.4*sin(s.x*.47-TAU*2.*U+2.))return 1.;
    float v=0.;
    const float N=35.;
    for(float i=0.;i<N;i++){
        float h=wrapN(i,N,61.),e=wrapN(i,N,67.);
        // From far off only every fourth stroke shows. The others swell up as they come near.
        int o=int(i)&3;if(int(i)%8==1)o=3;float far=o==0?34.:o==2?21.:13.;
        float z=mod((i+.5*h)*RUN/N-FLOW-3.,RUN)+3.;
        float lane=LANES[int(i)%5]+.16*(h-.5);
        if(o==1){
            // A slick, combed out along the current. Never near the middle, where it would stand
            // up straight and, crossing a crest, be a sword in the water.
            if(abs(lane)<.55)continue;
            float len=4.5+2.*e;
            for(float k=0.;k<2.;k++){
                float z1=z+len-k*RUN,t=(z1-p.z)/len;if(t<0.||t>1.||p.z>17.)continue;
                float x=lane*(bank(p.z)-1.)+.35*sin(t*3.+i*2.)*(h-.3);
                float th=max(.8,3.1*6.4/p.z)*pow(sin(PI*pow(t,.75)),.8);
                v=max(v,step(abs(p.x-x)*64./p.z,th));
            }
            continue;
        }
        if(z>far)continue;
        float g=6.4/z,grow=smoothstep(far,far*.72,z);
        vec2 c=vec2(64.*lane*(bank(z)-1.),192.)/z;
        float a=max(3.5,(13.+11.*e)*g)*grow,u=(s.x-c.x)/a;if(abs(u)>1.)continue;
        // A crest: a clean lip above, and foam hanging off it in two or three teeth.
        float skew=(h-.5)*1.2,arch=1.-pow(abs(u-skew*.3)/(1.+.3*abs(skew)),2.);
        float top=c.y-2.2*g*arch-max(.8,1.4*g)*(1.-u*u);
        float tooth=.5+.5*cos(u*(5.+4.*e)*1.6+h*9.),foot=c.y-1.3*g*arch+max(.8,2.9*g*(.35+.65*tooth))*(1.-u*u);
        v=max(v,step(top,s.y)*step(s.y,foot));
    }
    return v;
}
void river(vec2 uv){
    vec3 ro=vec3(0,HIGH,0),rd=normalize(vec3(uv.x,uv.y-HZ,1));
    vec2 s=vec2(uv.x,HZ-uv.y)/PIX;            // pixels from the vanishing point, y down
    INK=1.;
    if(s.y>0.){
        vec3 p=vec3(uv.x*192./s.y,0.,192./s.y);
        INK=water(s,p);
    }else INK=hood(s-vec2(2.,-11.));
    float t=march(ro,rd,1.,120.);
    if(t>0.&&(s.y<0.||t<HIGH/-rd.y)){
        vec3 p=ro+rd*t,n=normal(p,.01);
        float k=floor(Q.x/PIPE),r=wrapN(k+Q.z*13.,997.,41.),right=step(0.,p.x),px=footprint(t);
        // Only the faces that look back up the river take the light, each pipe a
        // long cut that narrows towards the water.
        float lo=.3+1.4*r,len=3.+3.*r,wide=right>0.?(t<16.?3.:2.):1.;
        float cut=sat((p.y-lo)/len)*.92*smoothstep(27.,17.,t),at=fract(Q.x/PIPE);cut*=step(1.3*px,cut*PIPE);
        INK=step(float(M),90.5)*step(.8,-n.z)*step(k,wide-.5)*step(at,cut)*step(max(.4,2.*px),Q.y);
        if(INK>.5){                             // no slivers: the face must still be there a pixel and a half further out
            float id=Q.z;vec3 r2=normalize(vec3(uv.x+(right*2.-1.)*PIX*1.6,uv.y-HZ,1));
            float t2=march(ro,r2,1.,120.);if(t2<0.||Q.z!=id||abs(t2-t)>1.5)INK=0.;
            map(p);
        }
        // Foam where the river tears along the rock.
        float foam=.10+.24*ring((p.z+FLOW)*30./RUN,30.,5.+right)+px*3.2*pow(noise(Q.x*1.9+Q.z*5.+.6*sin(TAU*2.*U)),1.5)*step(.8,-n.z)*smoothstep(-.2,.5,Q.x);
        if(p.y<max(foam,1.1*px))INK=1.;
    }
}
// ---- the lake ----------------------------------------------------------
// Evening above, a cutaway of the deep below. x from the middle, y down from the
// top row, both in pixels. The surface is row 13.
float firs(float x,float seed){                 // height of a ragged far shore
    float h=0.;
    for(float k=0.;k<2.;k++){
        float w=5.2-k*1.9,i=floor(x/w+k*.4),f=fract(x/w+k*.4)-.5,r=hash(vec2(i,seed+k));
        h=max(h,(2.2+3.4*r)*(1.-abs(f+.25*(r-.5))*2.));
    }
    return h;
}
void lake(vec2 uv){
    float x=uv.x/PIX,y=24.-uv.y/PIX,w=TAU*U;
    float top=13.+.55*sin(x*.13+w)+.35*sin(x*.31-2.*w+1.);
    if(y<top){
        // Pale sky, a black wooded point either side, their feet in bright water.
        float shore=9.6+.25*sin(x*.2),land=smoothstep(8.,40.,abs(x+9.)-4.);
        float hill=2.2*land+1.6*sin(x*.07+1.)*land+firs(x,3.)*smoothstep(.05,.6,land);
        INK=y>shore-1.-hill&&y<shore?0.:1.;
        return;
    }
    INK=0.;
    float d=y-13.;
    // The low sun leans in through the surface and frays out in the deep.
    const vec4 RAY[6]=vec4[6](vec4(-44.,4.2,25.,0.),vec4(-19.,2.6,16.,2.1),vec4(4.,6.0,33.,4.0),vec4(29.,2.8,19.,1.2),vec4(47.,5.0,29.,3.1),vec4(68.,3.4,34.,5.2));
    for(int i=0;i<6;i++){
        vec4 r=RAY[i];
        float len=r.z*(1.+.10*sin(w+r.w*2.)),k=d/len;if(k>1.)continue;
        float c=r.x-d*.62+1.6*sin(w+r.w),h=r.y*(.86+.14*sin(2.*w+r.w))*(1.-k*k);
        INK=max(INK,step(abs(x-c),h));
    }
    // A drowned pine, torn out of the bank roots and all, come to rest on the bottom with its
    // crown a little off the mud. Four roots claw at the water, three snapped boughs stand up.
    vec2 q=vec2(x-3.,y-43.);
    const vec4 PINE[10]=vec4[10](vec4(0.,0.,45.,-3.),                            // the trunk, then roots, then boughs: from, to
        vec4(1.,-.5,-5.,-9.5),vec4(0.,0.,-10.5,-4.),vec4(0.,.5,-10.,3.6),vec4(2.,1.,-2.5,6.),
        vec4(9.,-1.,11.5,-11.5),vec4(10.6,-5.,15.5,-8.5),vec4(20.,-1.5,24.5,-8.),vec4(35.5,-2.5,38.2,-11.),vec4(36.8,-5.5,42.,-8.5));
    const vec3 GIRTH[10]=vec3[10](vec3(3.3,1.0,.8),vec3(2.,.4,-2.2),vec3(2.2,.4,1.6),vec3(2.,.4,-1.6),vec3(1.8,.4,.8),
        vec3(1.6,.85,-.8),vec3(.95,.7,.5),vec3(1.4,.85,.8),vec3(1.4,.8,-.8),vec3(.95,.7,.5));   // thick, thin, and how far it bows
    float pine=1e3;
    for(int i=0;i<10;i++){
        vec4 l=PINE[i];vec3 g=GIRTH[i];vec2 n=normalize(l.zw-l.xy);
        pine=min(pine,sdBez(vec3(q,0),vec3(l.xy,0),vec3((l.xy+l.zw)*.5+vec2(-n.y,n.x)*g.z,0),vec3(l.zw,0),g.x,g.y));
    }
    if(pine<1.9)INK=pine<0.?1.:0.;
    // Its shadow side: one long cut that runs out along the trunk.
    if(q.x>4.&&q.x<27.&&abs(q.y-1.1+.05*q.x)<.62*(1.-q.x/40.)+.12)INK=0.;
    // Eelgrass, leaning together with the slow water.
    for(float i=0.;i<9.;i++){
        float left=step(i,5.5),h=hash(i+3.),bx=left>.5?-61.+i*4.6+2.*h:51.+(i-6.)*5.;
        float tall=(left>.5?13.+13.*h-i*1.3:9.+9.*h),k=(48.-y)/tall;if(k>1.)continue;
        float c=bx+k*k*(4.+2.2*sin(w+i*.9))+2.4*sin(k*5.-w+i*1.7)*k;
        float hw=.6+1.9*sin(PI*pow(1.-k,.8))*(1.-.3*k),e=abs(x-c)-hw;
        bool lit=mod(i,2.)<.5;
        if(e<0.)INK=lit?1.:0.;else if(e<1.)INK=0.;
    }
}
void shoot(vec2 uv){
    FLOW=float(FRAME)*.426667;FOC=1.;
    if(SHOT==0)river(uv);else lake(uv);
}
#include "head.glsl"
