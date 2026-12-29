// CORE. Everything a shot needs before anything is on the set.
//
// Screen: uv.x runs -1..1, uv.y runs -.5..+.5 (up). One OLED pixel is PIX wide.
// World:  y is up, one unit is about one metre.
// A shot writes tone (0 black .. 1 white) plus an id, rim and depth. head.glsl
// cuts tone at .5 on every supersample, so each surface is solid black or solid
// white with a hard edge before the picture is ever converted. No dithering.
// Set SPECK=1 where single lit pixels are meant: stars, sparks, rain, spray.
layout(location=0) out vec4 oInk;
layout(location=1) out float oDepth;
uniform float T;     // seconds since the cut
uniform float U;     // 0..1 through this shot
uniform float SEC;   // length of this shot in seconds
uniform float FILM;  // seconds since the start of the film
uniform int   SHOT;  // 0,1,2...
uniform vec2  RES;   // supersampled frame, normally 1024x512
uniform int   ARG;   // optional selector: site, incident, pose...
uniform float ARGF;
uniform int   FRAME; // frame number within the shot, loop or sprite strip

const float PI=3.14159265, TAU=6.2831853, PIX=2./128.;
float INK,GRAIN,SPECK,ID,RIM,DEPTH;   // what shoot() leaves for the lab
float FOC=1.6;       // focal length of the current camera, set by ray()

#define sat(x) clamp(x,0.,1.)
float ease(float x){x=sat(x);return x*x*(3.-2.*x);}
float ease(float a,float b,float x){return ease((x-a)/(b-a));}
float glide(float x){x=sat(x);return x*x*x*(x*(x*6.-15.)+10.);}   // no jerk at either end
float glide(float a,float b,float x){return glide((x-a)/(b-a));}
float bump(float a,float b,float c,float d,float x){return ease(a,b,x)*(1.-ease(c,d,x));}
float remap(float a,float b,float x){return sat((x-a)/(b-a));}
mat2  rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
float len2(vec2 p){return dot(p,p);}
float len2(vec3 p){return dot(p,p);}

// ---- noise -------------------------------------------------------------
float hash(float p){p=fract(p*.1031);p*=p+33.33;p*=p+p;return fract(p);}
float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
vec2  hash2(vec2 p){vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));q+=dot(q,q.yzx+33.33);return fract((q.xx+q.yz)*q.zy);}
vec3  hash3(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.xxy+p.yxx)*p.zyx);}
float noise(float x){float i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(hash(i),hash(i+1.),f);}
float noise(vec2 p){
    vec2 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float noise(vec3 p){
    vec3 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);
    return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
               mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
const mat2 M2=mat2(.8,.6,-.6,.8);
float fbm(vec2 p,int n){float s=0.,a=.5,w=0.;for(int i=0;i<n;i++){s+=a*noise(p);w+=a;a*=.5;p=M2*p*2.03+17.1;}return s/w;}
float fbm(vec3 p,int n){float s=0.,a=.5,w=0.;for(int i=0;i<n;i++){s+=a*noise(p);w+=a;a*=.5;p.xz=M2*p.xz;p=p*2.03+17.1;}return s/w;}
// Sharp crests, soft valleys. Good for ridgelines and rock.
float ridged(vec2 p,int n){
    float s=0.,a=.5,w=0.,k=1.;
    for(int i=0;i<n;i++){float r=1.-abs(2.*noise(p)-1.);r*=r;s+=a*r*k;w+=a;k=sat(r*1.4);a*=.5;p=M2*p*2.07+9.3;}
    return s/w;
}
// Domain-warped fbm. Smoke, marble, storm clouds.
float curl(vec2 p,int n){vec2 q=vec2(fbm(p,n),fbm(p+vec2(5.2,1.3),n));return fbm(p+2.2*q,n);}

// ---- brushwork ---------------------------------------------------------
// Bristle marks stuck to the surface, x runs along the stroke. px is the world
// size of an OLED pixel at the surface, so marks stay about `w` pixels wide at
// any distance without swimming over the form.
float strokes(vec2 p,float px,float w,float aspect){
    w=max(w,2.8);                          // a mark the panel can hold as a solid shape
    float l=log2(max(px*w,1e-6)),f=fract(l),s=exp2(floor(l));
    vec2 a=vec2(1./aspect,1.);
    float n=mix(noise(p*a/s+3.7*floor(l)),noise(p*a/(2.*s)+3.7*floor(l)+3.7),f);
    return sat((n-.5)*1.45+.5);
}
float strokes(vec2 p,float px){return strokes(p,px,1.6,5.);}
// Hard cut with a hand-carved edge. The brush b only pushes the border between
// light and shadow about; it never speckles the inside of either. k is the reach.
float dry(float tone,float b,float k){return step(.5,tone+(b-.5)*k*.6*sat(1.-abs(tone-.5)*3.6));}
// S curve around the cut. c=1 is linear, 2..4 is noir.
float noir(float x,float c){return sat((x-.5)*c+.5);}
float line(float d,float w){return sat(.5-(abs(d)-w*.5)/(PIX*.25));}  // stroke of width w in uv
float fill(float d){return sat(.5-d/(PIX*.25));}                      // inside of a uv distance

// ---- distances ---------------------------------------------------------
float smin(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float smax(float a,float b,float k){return -smin(-a,-b,k);}
float sdSphere(vec3 p,float r){return length(p)-r;}
float sdEll(vec3 p,vec3 r){float a=length(p/r),b=length(p/(r*r));return a<1e-4?-min(r.x,min(r.y,r.z)):a*(a-1.)/b;}
float sdBox(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float sdBox(vec2 p,vec2 b){vec2 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,q.y),0.);}
float sdCyl(vec3 p,float r,float h){vec2 d=abs(vec2(length(p.xz),p.y))-vec2(r,h);return min(max(d.x,d.y),0.)+length(max(d,0.));}
float sdTorus(vec3 p,float R,float r){return length(vec2(length(p.xz)-R,p.y))-r;}
float sdSeg(vec3 p,vec3 a,vec3 b){vec3 q=p-a,d=b-a;return length(q-d*sat(dot(q,d)/dot(d,d)));}
float sdSeg(vec2 p,vec2 a,vec2 b){vec2 q=p-a,d=b-a;return length(q-d*sat(dot(q,d)/dot(d,d)));}
float sdCap(vec3 p,vec3 a,vec3 b,float r){return sdSeg(p,a,b)-r;}
// Capsule that tapers from ra at a to rb at b. The limb of everything alive.
float sdLimb(vec3 p,vec3 a,vec3 b,float ra,float rb){vec3 q=p-a,d=b-a;float h=sat(dot(q,d)/dot(d,d));return length(q-d*h)-mix(ra,rb,h);}
float sdLimb(vec2 p,vec2 a,vec2 b,float ra,float rb){vec2 q=p-a,d=b-a;float h=sat(dot(q,d)/dot(d,d));return length(q-d*h)-mix(ra,rb,h);}
// Quadratic bezier of varying thickness (Inigo Quilez). Tails, necks, reins.
float sdBez(vec3 pos,vec3 A,vec3 B,vec3 C,float ra,float rc){
    vec3 a=B-A,b=A-2.*B+C,c=a*2.,d=A-pos;
    float kk=1./max(dot(b,b),1e-6),kx=kk*dot(a,b),ky=kk*(2.*dot(a,a)+dot(d,b))/3.,kz=kk*dot(d,a);
    float p=ky-kx*kx,p3=p*p*p,q=kx*(2.*kx*kx-3.*ky)+kz,h=q*q+4.*p3,t;
    if(h>=0.){h=sqrt(h);vec2 x=(vec2(h,-h)-q)/2.;vec2 uv=sign(x)*pow(abs(x),vec2(1./3.));t=sat(uv.x+uv.y-kx);return length(d+(c+b*t)*t)-mix(ra,rc,t);}
    float z=sqrt(-p),v=acos(clamp(q/(p*z*2.),-1.,1.))/3.,m=cos(v),n=sin(v)*1.732050808;
    vec2 t2=clamp(vec2(m+m,-n-m)*z-kx,0.,1.);
    float d1=length(d+(c+b*t2.x)*t2.x)-mix(ra,rc,t2.x),d2=length(d+(c+b*t2.y)*t2.y)-mix(ra,rc,t2.y);
    return min(d1,d2);
}
// Two-bone reach. Returns the elbow or knee for a limb from a to b, bending towards `pole`.
vec3 joint(vec3 a,vec3 b,float l1,float l2,vec3 pole){
    vec3 d=b-a;float L=clamp(length(d),abs(l1-l2)+1e-3,l1+l2-1e-3);d=normalize(d);
    float x=(l1*l1-l2*l2+L*L)/(2.*L),h=sqrt(max(l1*l1-x*x,0.));
    vec3 n=pole-d*dot(pole,d);return a+d*x+normalize(n+1e-5)*h;
}

// ---- lenses ------------------------------------------------------------
struct Cam{vec3 ro;vec3 r,u,f;float foc;};
Cam lens(vec3 ro,vec3 ta,float foc,float roll){
    Cam c;c.ro=ro;c.f=normalize(ta-ro);c.r=normalize(cross(vec3(sin(roll),cos(roll),0),c.f));c.u=cross(c.f,c.r);c.foc=foc;FOC=foc;return c;
}
Cam lens(vec3 ro,vec3 ta,float foc){return lens(ro,ta,foc,0.);}
vec3 ray(Cam c,vec2 uv){return normalize(uv.x*c.r+uv.y*c.u+c.foc*c.f);}
vec3 toScreen(Cam c,vec3 p){p-=c.ro;float z=dot(p,c.f);return vec3(c.foc*vec2(dot(p,c.r),dot(p,c.u))/z,z);}  // uv, depth
vec2 skyScreen(Cam c,vec3 d){float z=dot(d,c.f);return c.foc*vec2(dot(d,c.r),dot(d,c.u))/z;}                // direction to uv
float footprint(float dist){return dist*PIX/FOC;}   // world size of an OLED pixel at that distance
// Hand-held breath and wheel rumble. Small numbers: .002 is a tripod in wind.
vec2 shake(float amount,float rate){return amount*vec2(noise(T*rate)-.5,noise(T*rate+71.)-.5)*2.;}
