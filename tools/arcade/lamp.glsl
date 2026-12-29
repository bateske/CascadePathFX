// LAMPLIGHT. What every picture of the arcade shares: the camera, the inks and the lamp.
// Include core.glsl, march.glsl and then this. A picture defines
//     void scene(vec3 p);          the models, with put(distance, material, coordinates)
//     vec4 paint(vec2 at);         the colour at a pixel, x right, y down, and EDGE
//
// Every surface is one of five flat tones of its ink. cel() picks the tone from the
// light, so the border between two tones is a clean edge, like a woodcut in colours.
uniform vec2 SIZE;             // the finished picture, or one cell of it, in pixels
uniform int  CELL;
uniform sampler2D PLATES;uniform vec4 PLATE[24];
float EDGE;                    // jumps where an ink line belongs: use outline(id, depth)

// ---- camera. y up, metres. A view camera: walls stay upright and flat fronts stay square,
// whatever the height of the lens. `rise` slides the picture instead of tilting it.
vec2 screen(vec2 at){return vec2(at.x*2./SIZE.x-1.,-(at.y-SIZE.y*.5)*2./SIZE.x);}   // x -1..1, y up
vec3 view(vec2 uv,float foc,vec2 rise){FOC=foc;return normalize(vec3(uv+rise,foc));}   // looks along +z
float walk(vec3 ro,vec3 rd,float tmin,float tmax){       // finer than march(), for large pictures
    float t=tmin,e=.35/(SIZE.x*FOC);
    for(int i=0;i<400;i++){float d=map(ro+rd*t);if(d<e*t+2e-5){map(ro+rd*t);return t;}t+=d*.85;if(t>tmax)break;}
    return -1.;
}
float dark(vec3 p,vec3 lamp){                            // 1 where the lamp cannot see p
    int m=M;vec3 q=Q;vec3 l=lamp-p;float far=length(l);l/=far;float t=.012,hit=0.;
    for(int i=0;i<160;i++){float d=map(p+l*t);if(d<.0006){hit=1.;break;}t+=max(d*.8,.0012);if(t>far-.05)break;}
    M=m;Q=q;return hit;
}
void outline(float id,float depth){EDGE=id*10.+log2(max(depth,.01))*2.;}   // step=.25 catches 9 % in depth

// ---- inks. Darkest first. Five tones: shadow, dim, plain, lit, glint.
#define INKS vec3[5]
vec3 hex(int c){return vec3((c>>16)&255,(c>>8)&255,c&255)/255.;}
const int NIGHT[5]=int[5](0x0b0807,0x120a06,0x1c110a,0x2a1a10,0x3b2516);     // what the lamp does not reach
const int PINE [5]=int[5](0x3a1f10,0x6b3c1c,0xa2632e,0xcf9148,0xf2c27a);     // new boards
const int OAK  [5]=int[5](0x24130b,0x452413,0x6f3e1d,0x9a5d2c,0xcf9250);     // the bar, posts, old boards
const int BARN [5]=int[5](0x2b0f0b,0x561a12,0x8a2a1b,0xb8452a,0xe5794a);     // red paint
const int BRASS[5]=int[5](0x3b230b,0x7a4c14,0xb67f22,0xe6b548,0xffeaa0);
const int IRON [5]=int[5](0x100d0d,0x231f20,0x3d3839,0x66605e,0xb4a798);
const int PAPER[5]=int[5](0x5d4226,0xa07c4b,0xd4b47c,0xf0dba8,0xfff3cf);
const int GREEN[5]=int[5](0x0f1a12,0x1f3a26,0x3a6139,0x6d9450,0xc4d98a);     // bottles, felt
const int ROPE [5]=int[5](0x3f2a14,0x7a5a2c,0xb08c4e,0xd9ba78,0xf6e2ab);
const int MOON [5]=int[5](0x141a2b,0x26324d,0x47587a,0x8593a8,0xd9dccf);     // outside
const vec3 FLAME=vec3(1.,.93,.66),FIRE=vec3(1.,.70,.26);

// The tone for a light of 0..1, with borders at .12 .34 .60 .88. b is a brush in 0..1
// that pushes the borders about by up to `rough`, so a shadow looks cut and not computed.
int   tone(float light,float b,float rough){light+=(b-.5)*rough;return int(step(.12,light)+step(.34,light)+step(.60,light)+step(.88,light));}
vec3  cel(const int ink[5],float light,float b,float rough){return hex(ink[tone(light,b,rough)]);}
vec3  cel(const int ink[5],float light){return cel(ink,light,.5,0.);}
vec3  under(const int ink[5],int t){return hex(ink[clamp(t,0,4)]);}          // when you want to step a tone yourself

// How brightly a lamp of strength k (reach in metres) lights p.
float lamp(vec3 p,vec3 n,vec3 at,float k){vec3 l=at-p;float d2=dot(l,l);return sat(dot(n,l)/sqrt(d2))*k*k/(k*k+d2)*(1.-dark(p+n*.004,at));}

// ---- signs -------------------------------------------------------------
// Distance to the letters of sign i at uv (0..1, y down), in heights of the sign. Negative inside.
float carve(int i,vec2 uv){
    if(uv.x<0.||uv.x>1.||uv.y<0.||uv.y>1.)return 1.;
    vec4 r=PLATE[i];vec2 g=vec2(.5/2048.,.5/4096.);
    return textureLod(PLATES,clamp(r.xy+uv*r.zw,r.xy+g,r.xy+r.zw-g),0.).r;
}
