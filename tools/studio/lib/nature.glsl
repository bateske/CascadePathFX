// NATURE. Skies with weather in them, and the inside of a forest.
//
//   cumulus(ro,rd,l,at,size,w,seed,t)  (cover, tone) of one heaped cloud, a solid
//       thing with a lit side and a black one. at is the middle of its flat base,
//       size its scale, w 1.4 to 2.6 how many heaps long. Any units, as long as
//       ro and at agree. mix(INK,k.y,k.x) lays it over the sky. With l behind the
//       camera it is white with a black belly; with the sun behind it, it turns
//       black and only the edge towards the sun burns. Seeds 1, 4 and 7 are good.
//   godrays(uv,at,n,reach,seed)        solid beams from a point on the screen
//   cirrus(rd,wind,cover,fine,seed)    sweeping combed ice, 0 or 1
//   shelfcloud(ro,rd,l,near,t)         storm front in km. t<0 is open sky: paint
//       that white, and put black ground under it
//   spindrift(uv,at,len,seed)          snow banner from a summit
//   grove(p,open) in scene(), paintGrove, groveLight as the shadow term, and
//       groveShafts for the beams. l=normalize(vec3(.45,.95,.55)), size 2.2.
//       Stand an animal in the clearing at the origin and light it with
//       groveLight too, so it steps in and out of the sun.
#include "march.glsl"
// Heaped cloud, solid enough to cast shade on itself. Base on y=0, one unit
// of puff, `w` units of half width.
float natPuffs(vec3 p){
    vec3 i=floor(p),f=p-i;float d=1.;
    for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)for(int z=-1;z<=1;z++){
        vec3 o=vec3(x,y,z),r=o+hash3(i+o)-f;d=min(d,dot(r,r));
    }
    return 1.-d;
}
float natBillow(vec3 p,int n){
    float s=0.,a=.62;
    for(int i=0;i<n;i++){s+=a*natPuffs(p);a*=.42;p.xz=M2*p.xz;p=p*2.2+11.3;}
    return s;
}
float natCumulus(vec3 p,float w,float seed,int n){
    float d=1e3;
    for(int i=0;i<9;i++){
        vec2 k=hash2(vec2(float(i),seed)),m=hash2(vec2(float(i)+31.,seed));
        float x=(float(i)/8.*2.-1.)*w*.86+(k.x-.5)*.5,mid=1.-x*x/(w*w*1.05);
        float r=.34+.34*k.y*mid;
        vec3 c=vec3(x,.20+(.35+.75*m.x)*mid,(m.y-.5)*.8);
        d=smin(d,length((p-c)*vec3(.92,1,1))-r,.16);
    }
    if(d>.6)return d-.3;
    d-=.34*(natBillow(p*1.5+seed*3.1+vec3(0,-T*.02,T*.03),n)-.45);
    return smax(d,-p.y+.10*noise(p.xz*2.+seed),.10);
}
// Returns coverage and tone. l points at the light. Front light carves the
// heads, back light burns the edge.
vec2 cumulus(vec3 ro,vec3 rd,vec3 l,vec3 at,float size,float w,float seed,out float t){
    vec3 o=(ro-at)/size,c=vec3(0,.6,0);t=-1.;
    // bounding ellipsoid
    vec3 e=vec3(w+.75,1.45,1.35),oo=(o-c)/e,dd=rd/e;
    float A=dot(dd,dd),B=dot(oo,dd),C=dot(oo,oo)-1.,H=B*B-A*C;if(H<0.)return vec2(0);
    H=sqrt(H);float s=max((-B-H)/A,0.),far=(-B+H)/A;if(far<0.)return vec2(0);
    float d=0.,near=1e3;
    for(int i=0;i<60;i++){d=natCumulus(o+rd*s,w,seed,2);near=min(near,d);if(d<.006||s>far)break;s+=max(d*.75,.006);}
    if(s>far)return vec2(0);
    t=s*size;vec3 p=o+rd*s;
    vec2 k=vec2(1,-1)*.5773;float h=.06;
    vec3 n=normalize(k.xyy*natCumulus(p+k.xyy*h,w,seed,2)+k.yyx*natCumulus(p+k.yyx*h,w,seed,2)+k.yxy*natCumulus(p+k.yxy*h,w,seed,2)+k.xxx*natCumulus(p+k.xxx*h,w,seed,2));
    float sh=1.;
    for(int i=1;i<=7;i++){float q=.05*float(i*i)+.08;sh=min(sh,.5+3.*natCumulus(p+l*q,w,seed,1)/q);}
    float front=dot(n,l)*.85+.42-.5*(1.-sat(sh));
    // Against the light only the edge nearest the sun burns, and it tapers off.
    float to=dot(rd,l);vec3 l2=normalize(l-rd*to+1e-4);
    float edge=1.-sat(dot(n,-rd)),close=pow(sat(to),10.);
    float back=edge*(.60+.75*close)+.50*dot(n,l2)*(.45+close);
    return vec2(1.,mix(front+.55*smoothstep(.05,.5,p.y)-.45,back,smoothstep(.1,.5,to)));
}

// Shafts of light out of `at`: solid wedges with clean sides that open and
// close slowly. n beams to the full circle, reach in uv. Returns 0 or 1.
// Draw them over the sky and under everything that stands in front.
float godrays(vec2 uv,vec2 at,float n,float reach,float seed){
    vec2 d=uv-at;float a=atan(d.x,-d.y)/TAU*n,r=length(d);
    float g=0.;
    for(int j=-1;j<=1;j++){
        float i=floor(a)+float(j);vec2 h=hash2(vec2(i,seed));
        float mid=i+.5+.6*(h.x-.5)+.12*sin(T*(.3+.4*h.y)+h.x*40.);
        float w=(.10+.26*h.y)*(.75+.25*sin(T*(.5+.5*h.x)+h.y*30.));
        float end=reach*(.55+.7*hash(i*3.1+seed));
        g=max(g,step(abs(a-mid),w*smoothstep(end,end*.55,r)));
    }
    return g;
}
// ---- storm -----------------------------------------------------------------
// A shelf cloud: stacked plates turning about a tower far behind. Units are
// kilometres, the lip hangs at y=.55 and its nearest point is at the origin,
// the storm stands towards +z. Look at it from z=-3 or so. near 0..1 rolls it
// towards you. Light it from the side; the edges of the plates catch it.
float natShelf(vec3 p){
    vec2 q=p.xz-vec2(0,5.2);float rho=length(q),a=atan(q.x,-q.y);
    float spin=a*5.2-T*.07;                                       // everything slides round together
    float y=p.y-.55-.10*sin(a*2.3+1.)-.16*(noise(vec2(spin*.9,2.))-.5);
    float torn=.17*noise(vec2(spin*3.4,T*.15))*smoothstep(.3,.0,y)-.05;
    float u=(y+.13*noise(vec2(spin*.7,y*1.4)))*3.3,i=floor(u),f=u-i;
    float plate=.34*pow(sin(f*PI),.55)*(.55+.8*noise(vec2(spin*1.3+i*3.7,i)));   // rounded lips
    float r=5.15+y*1.25+plate+.10*noise(vec2(spin*4.,y*7.));
    return max((rho-r)*.55,-(y+torn)*.7);
}
float shelfcloud(vec3 ro,vec3 rd,vec3 l,float near,out float t){
    vec3 o=ro+vec3(0,0,near*2.2);float d;t=.2;
    for(int i=0;i<120;i++){d=natShelf(o+rd*t);if(d<.0015*t||t>14.||(rd.y>0.&&(o+rd*t).y>6.))break;t+=max(d*.8,.002);}
    if(d>=.0015*t){t=-1.;return 0.;}
    vec3 p=o+rd*t;float e=.7*footprint(t)+.01;vec2 k=vec2(1,-1)*.5773;
    vec3 n=normalize(k.xyy*natShelf(p+k.xyy*e)+k.yyx*natShelf(p+k.yyx*e)+k.yxy*natShelf(p+k.yxy*e)+k.xxx*natShelf(p+k.xxx*e));
    if(n.y>-.55)return .30+1.1*dot(n,l);
    // Under the lip: a black torn edge, then rain with the light behind it.
    vec2 q=p.xz-vec2(0,5.2);float a=atan(q.x,-q.y)*5.2-T*.07;
    return step(length(q),4.75+.55*noise(vec2(a*2.6,T*.2))-.5*noise(a*.8+4.));
}
// Mares' tails, high ice drawn out by the wind, by view direction. Long tapered
// strokes that sweep up from the horizon and hook over. 0 or 1. cover .3 is a
// few, .5 a sky full. fine 1 is broad, 2 is combed.
float cirrus(vec3 rd,vec2 wind,float cover,float fine,float seed){
    if(rd.y<.03)return 0.;
    vec2 p=rd.xz/(rd.y+.20)*1.3+wind*T;
    p=rot(.42)*p;p.y+=.40*sin(p.x*.85+seed)+.30*(noise(p*.9+seed)-.5);
    float body=noise(vec2(p.x*.75+seed*3.,p.y*1.9*fine));
    float comb=noise(vec2(p.x*1.0+p.y*.8,p.y*6.5*fine+seed));
    return step(1.-cover,body*.55+comb*.45);
}
// Snow torn off a summit by the gale: a banner from `at`, len long in uv,
// blowing towards +x (negative len for the other way). Returns 0 or 1.
// Draw it over sky and mountain both.
float spindrift(vec2 uv,vec2 at,float len,float seed){
    vec2 q=uv-at;float L=abs(len);q.x*=sign(len);
    float u=q.x/L;if(u<-.03||u>1.1)return 0.;
    float mid=L*(.20*u-.16*u*u)+.03*L*sin(u*9.-T*5.+seed)*u;
    float w=L*(.030+.17*u*(1.-.35*u));
    float v=(q.y-mid)/w;if(abs(v)>1.4)return 0.;
    float n=noise(vec2(u*5.-T*2.6,v*1.6+seed))*.65+noise(vec2(u*11.-T*4.4,v*3.2+seed*2.))*.35;
    return step(.10+.62*u*u+.42*v*v*(.4+u),n);
}
// ---- inside the forest -------------------------------------------------
// Great trunks for march(), rooted on y=0, about one every four metres, with
// a clearing of radius `open` round the origin. Light falls through holes in
// the roof: groveLight says whether a point stands in a shaft.
const int TRUNK=77,DUFF=78;
void grove(vec3 p,float open){
    float h=.14*(noise(p.xz*.45)-.5)+.05*noise(p.xz*1.9);
    put((p.y-h)*.8,DUFF,p);
    const float g=4.;vec2 c=floor(p.xz/g);float best=9.;vec3 bq=p;
    for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
        vec2 id=c+vec2(i,j),r=hash2(id+3.3),at=(id+.18+.64*r)*g;
        if(length(at)<open||hash(id+8.1)<.16)continue;
        vec3 q=p-vec3(at.x,0,at.y);
        q.xz-=vec2(r.y-.5,r.x-.5)*.09*q.y;                         // none of them is plumb
        float a=atan(q.z,q.x),R=(.24+.34*r.x*r.y)*(1.-.012*q.y);
        R+=.34*R*exp(-max(q.y,0.)*2.4)*(2.2+1.3*sin(a*3.+r.x*9.)+.9*sin(a*5.+r.y*9.));   // buttress roots
        R+=.030*sin(a*9.+2.*noise(q.y*.9+r.x*9.));                  // deep bark
        float d=(length(q.xz)-R)*.75;
        // A couple of dead stubs.
        for(int k=0;k<2;k++){float y=1.9+2.6*hash(id+float(k)*3.1),b=TAU*hash(id+float(k)*5.7);vec3 e=vec3(cos(b),-.18,sin(b));d=min(d,sdLimb(q,vec3(0,y,0),vec3(0,y,0)+e*(R+.35+.5*r.x),.05,.022));}
        if(d<best){best=d;bq=q;}
    }
    put(best,TRUNK,bq);
}
float groveLight(vec3 p,vec3 l,float size){
    vec3 r=normalize(cross(vec3(0,1,0),l)),u=cross(l,r);
    vec2 q=vec2(dot(p,r),dot(p,u))/size+vec2(.02,.013)*T;
    return smoothstep(.61,.65,noise(q+5.)+.10*(noise(q*3.1)-.5));
}
// The shafts themselves, seen in the damp air between the eye and tmax. Put it
// straight into INK over black. thick .7 is a few blades, 1.3 a cathedral.
// They read best when l leans across the picture or towards the lens.
float groveShafts(vec3 ro,vec3 rd,float tmax,vec3 l,float size,float thick){
    float s=0.;tmax=min(tmax,20.);const int N=56;
    for(int i=0;i<N;i++){float t=2.+(tmax-2.)*(float(i)+.5)/float(N);vec3 p=ro+rd*t;
        s+=groveLight(p,l,size)*smoothstep(2.,5.,t)*smoothstep(-.1,.3,p.y);}
    return s/float(N)*max(tmax-2.,0.)*.15/size*thick;
}
float paintGrove(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    vec3 p=Q;
    if(M==DUFF)return sh*step(.2,l.y)*.9+amb;
    return .10+amb+1.1*sat(dot(n,l)*1.4-.25)*sh;
}
