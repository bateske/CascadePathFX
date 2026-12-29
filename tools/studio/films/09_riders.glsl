// 09 RIDERS. The same moon four times: in the sky, in the water, in a man's eye, on a barrel.
//
// 0 they come over the ridge out of nowhere, and the last of them stops to look
//@ shot 3.4 sharp=.8 hold=.05 key=-.5,.8
// 1 the moon again, but it trembles. It is lying in a ford
//@ shot 2.6 sharp=.8 hold=.05 key=-.5,.8
// 2 one of them has stopped, inside the moon. A hat, a rag, and a head that turns. The eyes find us
//@ shot 2.8 sharp=.8 hold=.05 key=.7,.8
// 3 and somebody is awake. The lever, the last of the fire, and the moon on the barrel
//@ shot 2.2 sharp=.8 hold=.05 key=.3,1
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "faces.glsl"
#include "fire.glsl"
const int GROUND=80;
Face F;float TURN;
float RX,RK,GAIT;                                            // the last rider: where he is, how high he rears
float crest(float x){return .20*sin(x*.45+.6)+.26*noise(x*.6+3.)+.13*noise(x*1.7)+.05*noise(x*5.)-.10*max(-x-1.,0.)+.05*x;}
// The path climbs the far side of the hill, so a hat comes up first, then a man, then a horse.
float path(float x){return crest(x)-3.1*smoothstep(.6,5.6,x)-.06;}
vec3 seat(vec3 p,float x,float z){
    vec3 q=p-vec3(x,path(x),z);q.x=-q.x;
    float up=(path(x-.7)-path(x+.7))/1.4;
    q.xy=rot(atan(up)*.8)*q.xy;return q;
}
// The ford. Three horses, and where and when each hoof comes down. The first one
// lands in the middle of the moon at T0. The last goes by so close that it is the cut.
const float V1=7.6,T0=.95;
float ht(){return T<T0?T:T0+(T-T0)*.56;}                 // and then time goes thick
float ford(int i){return i==0?8.2:i==1?12.75:17.2;}    // a clear length of moonlight between one tail and the next nose
float HZ(int i){return 0.;}
float HS1(int i){return i==0?.065:i==1?.80:.6;}
// Hoof j of horse i, k strikes ago: x, z, age in seconds, weight.
vec4 strike(int i,int j,int k){
    bool hind=j<2;float s=(j&1)==0?1.:-1.,left=s>0.?0.:1.,off=hind?.12*left:.43+.13*left,ph=V1*ht()/4.7+HS1(i)*.37-off;
    float n=floor(ph)-float(k),d=4.7*(n+off-HS1(i)*.37);
    return vec4(ford(i)-d-(hind?-.66:.50)-.49,HZ(i)+s*.12,(V1*ht()-d)/V1,hind?1.:.8);
}
// The lever gun, close. One unit is ten centimetres. It points along +x, at them.
// G_LV 0..1 is the lever thrown down and forward, the hand goes with it.
bool limb2(vec2 p,vec2 a,vec2 b,float ra,float rb){return sdLimb(p,a,b,ra,rb)<0.;}
const int G_IRON=90,G_WOOD=91,G_HAND=92,G_SLEEVE=93,G_BRASS=94;
float G_LV,G_AIM;bool G_DOWN;                    // G_DOWN: the lever hand is drawn on the glass instead
vec3 G_SHELL;float G_SPIN;
void leverGun(vec3 p){
    float bar=min(sdLimb(p,vec3(.8,.17,0),vec3(8.,.17,0),.105,.095),sdLimb(p,vec3(.8,-.07,0),vec3(6.2,-.07,0),.085,.085));
    float box=sdBox(p-vec3(0,.0,0),vec3(.92,.27,.10))-.03;
    put(min(bar,box),G_IRON,p);
    put(sdLimb(p,vec3(-.78,.22,0),vec3(-.98+.10*G_LV,.50-.16*G_LV,0),.055,.075),G_IRON,p);          // hammer
    float w=sdLimb(p,vec3(1.0,.03,0),vec3(3.1,.05,0),.215,.185);                              // fore end
    float b=smin(sdLimb(p,vec3(-.85,-.02,0),vec3(-1.9,-.30,0),.20,.19),sdLimb((p-vec3(-1.9,-.30,0))*vec3(1,1,1.4),vec3(0),vec3(-2.9,-.75,0),.21,.52),.2);
    put(min(w,b),G_WOOD,p);
    // the lever and the hand in it turn about a pin under the breech
    vec3 q=p-vec3(.05,-.24,0);q.xy=rot(.95*G_LV)*q.xy;
    if(!G_DOWN){
    float loop=max(abs(sdLimb(q.xy,vec2(-.62,-.24),vec2(-1.22,-.46),.17,.19))-.045,abs(q.z)-.06);
    put(min(loop,sdLimb(q,vec3(0),vec3(-.45,-.12,0),.05,.05)),G_IRON,q);
    float h=1e3;
    for(int i=0;i<3;i++){                                                                     // three fingers through it
        float f=float(i);vec3 k=vec3(-.66-.27*f,-.20-.10*f,-.17);
        h=smin(h,sdLimb(q,k,k+vec3(-.10,-.27,.02),.125,.115),.03);
        h=smin(h,sdLimb(q,k,k+vec3(-.17,.19,.02),.125,.135),.04);
    }
    h=smin(h,sdEll(q-vec3(-1.32,-.05,-.12),vec3(.38,.30,.22)),.10);                           // back of the hand
    h=smin(h,sdLimb(q,vec3(-1.15,.16,-.10),vec3(-.72,.30,-.06),.12,.09),.06);                 // thumb over the wrist
    h=smin(h,sdLimb(q,vec3(-1.45,-.12,-.12),vec3(-1.95,-.42,-.14),.21,.20),.12);
    put(h,G_HAND,q);
    put(sdLimb(q,vec3(-1.98,-.44,-.15),vec3(-4.6,-2.0,-.5),.33,.52)+.012*sin(q.x*6.+q.y*3.),G_SLEEVE,q);
    }
    float h;
    // the other hand, under the fore end, fingers coming up over the near side
    h=sdEll(p-vec3(2.0,-.27,.02),vec3(.55,.20,.22));
    for(int i=0;i<4;i++){float x=1.62+.25*float(i);h=smin(h,sdLimb(p,vec3(x,-.28,-.14),vec3(x+.05,.03,-.235),.125,.105),.03);}
    put(h,G_HAND,p);
    put(sdLimb(p,vec3(1.75,-.45,.10),vec3(-.6,-2.4,.7),.30,.50)+.03*sin(p.x*7.-p.y*6.),G_SLEEVE,p);
}
// The lever thrown down, and the hand in it. v is a panel pixel from the pin, y down, back
// is how far it has still to swing. 1 light, 0 dark, -1 nothing.
float leverHand(vec2 v,float back){
    vec2 q=rot(-back)*v,wr=rot(back)*vec2(-14.,14.5);
    // three fingers through the loop and round the back of it
    for(int i=0;i<3;i++){
        float f=float(i);vec2 a=vec2(-10.5-.4*f,7.4+4.9*f),b=vec2(-1.6-1.1*f,8.6+4.7*f);
        float d=sdLimb(q,a,b,2.2,1.9);if(d<0.)return 1.;if(d<.95&&q.x>-9.5)return 0.;
    }
    // the loop itself, open to the dark
    float r=sdLimb(q,vec2(-.6,8.),vec2(-3.4,16.6),5.4,5.6);
    if(abs(r)<1.35||limb2(q,vec2(1.,-2.),vec2(1.6,4.),1.7,1.5))return 1.;
    // back of the hand, the thumb laid over it, the wrist, and a cuff
    float h=min(length((rot(.25)*(q-vec2(-12.5,12.5)))/vec2(5.6,7.6))-1.,1.);
    if(limb2(q,vec2(-12.,6.5),vec2(-5.,2.6),2.3,1.8))return 1.;
    if(h<0.)return 1.;
    vec2 el=vec2(-62.,34.),n=normalize(el-wr);float s=dot(v-wr,n),w=abs(dot(v-wr,vec2(-n.y,n.x)));
    if(s>0.&&s<9.&&w<4.3)return 1.;
    if(s>=9.&&s<10.4&&w<7.)return 0.;
    if(s>=10.4){                                         // the sleeve: fire under it, a line of moon along the top
        float e=dot(v-wr,vec2(-n.y,n.x)),k=5.2+.10*(s-10.4);
        if(abs(e)<k)return e>k-1.05||e<-.2-1.3*sin(s*.16)?1.:0.;
    }
    return -1.;
}
// The one who stops, close. Hat, rag and collar are cut for this shot: a brim you could
// shelter under, a bandanna in one lit plane with three folds in it, wings of black collar.
// The bones and the eyes are the ones in faces.glsl.
const int L_HAT=85,L_RAG=86,L_COAT=87,L_FAR=88;
void leader(vec3 p,Face f){
    float bd=sdEll(p-vec3(-.1,-.6,0),vec3(2.6,2.8,2.9));
    if(bd>.6){put(bd,L_HAT,p);return;}
    vec3 h=fcHead(p,f,vec3(-.28,-1.05,0));
    float s=h.z<0.?-1.:1.;vec3 a=vec3(h.xy,abs(h.z));
    float d=fcJonahSkin(h,f);
    vec3 e=a-vec3(.720,-.02,.365);e.xz=rot(-.22)*e.xz;e.yz=rot(-.22)*e.yz;
    float up=mix(.44+.5*f.gaze.y,-.2,f.lid),lo=-.46+.35*f.gaze.y*(1.-f.lid);
    d=fcLids(d,e,.285,up,min(lo,up+.02),.04);
    put(d*.9,FSKIN,h);
    fcBall(e,.285,f.gaze,s,up,min(lo,up+.02),.026,f.lid);if(M==FEYE&&s<0.)M=L_FAR;                // the eye on the dark side
    // the rag: tented on the nose, drawn in and let out, a point of it on his chest
    float puff=.05*f.breath;
    float k=sdEll(h-vec3(.16,-.45,0),vec3(.84,.66,.80));
    k=smin(k,sdLimb(h,vec3(1.13,-.25,0),vec3(.98+puff,-.85,0),.235,.27),.30);
    k=smin(k,sdLimb(h,vec3(.76+puff,-.9,0),vec3(.60,-1.85,.05),.42,.10),.28);
    k=smax(k,h.y+.25+.03*h.z-.20*smoothstep(.36,.0,a.z),.04);
    put(k*.8,L_RAG,h);
    // the hat
    vec3 q=h-vec3(-.06,.47,0);q.xy=rot(.02)*q.xy;q.yz=rot(.07)*q.yz;
    float el=length(q.xz/vec2(1.95,1.72)),side=q.z/1.72;
    float y=.34*side*side*smoothstep(1.7,.1,q.x)-.20*smoothstep(.55,1.9,q.x)-.10*smoothstep(-.6,-1.9,q.x)+.05*sin(q.x*2.1+q.z*1.5);
    float brim=smax(abs(q.y-y)-.045,(el-1.)*1.4,.04)*.7;
    float hy=sat(q.y);vec2 rad=mix(vec2(1.0,.88),vec2(.84,.66),hy);
    float c=(length(q.xz/rad)-1.)*.64;
    c=smax(c,(q.y-1.08+.10*q.x+.34*exp(-q.z*q.z*14.)*smoothstep(-.95,.3,q.x))*.8,.16);
    c=smax(c,-(length((q-vec3(.74,.92,.60))*vec3(.8,1.,1.))-.34),.16);
    c=smax(c,-(length((q-vec3(.74,.92,-.60))*vec3(.8,1.,1.))-.34),.16);
    c=max(c,-q.y-.1);
    put(smin(brim,c,.10),L_HAT,q);
    put(fcJonahHair(h,a),L_HAT,h);
    // the coat, collar up
    vec3 b=p;b.y-=.05*f.breath;
    float w=sdEll(b-vec3(-.40,-2.35,0),vec3(1.10,1.05,2.7));
    w=smin(w,sdLimb(vec3(b.xy,abs(b.z)),vec3(-.35,-1.15,.2),vec3(-.45,-1.45,1.9),.45,.50),.3);
    put(w*.8,L_COAT,b);
    float up_=b.y+1.35,col=abs(length((b.xz-vec2(-.28,0))/vec2(1.,1.1))-(.80+.20*up_+.05*b.z))-.07;
    col=smax(col,abs(b.y+1.24+.12*b.x-.38*(abs(b.z)-.60))-.62,.05);
    col=max(col,(b.x-.05)-abs(b.z)*.9);
    put(col*.7,L_COAT,b);
}
// Three folds in the rag, cut in from its edges: from the nose to the jaw, from the knot
// to under the nose, and one up from the point of it. Fixed to the cloth.
float ragFolds(vec3 q){
    vec3 p=vec3(q.z,q.y,0);
    float d=sdBez(p,vec3(.17,-.24,0),vec3(.42,-.56,0),vec3(.50,-1.02,0),.010,.050);
    d=min(d,sdBez(p,vec3(.86,-.46,0),vec3(.66,-.52,0),vec3(.52,-.42,0),.050,.008));
    d=min(d,sdBez(p,vec3(.16,-1.45,0),vec3(.22,-1.05,0),vec3(.08,-.62,0),.075,.008));
    return d;
}
void scene(vec3 p){
    if(SHOT==0){
        put((p.y-crest(p.x)+.3*max(p.z-.4,0.))*.7,GROUND,p);
        for(int i=0;i<3;i++){
            float s=float(i),d=T*7.2+s*1.9,x=6.1+s*3.5+.6*sin(s*5.)-T*7.2;
            if(abs(x)<9.)horseman(seat(p,x,1.0+.5*s),d,HORSE_GALLOP,1.,s*1.3,i==1?RIFLE:BARE);
        }
        float k=RK;vec3 q=seat(p,RX,.9);
        q.xy-=vec2(-.55,0);q.xy=rot(.22*k)*q.xy;q.xy+=vec2(-.55,0);
        if(k>0.)horseman(q,0.,HORSE_REAR,k,2.,RIFLE);else horseman(q,-RX,HORSE_GALLOP,GAIT,.4,RIFLE);
    }else if(SHOT==1){
        for(int i=0;i<3;i++){float d=V1*ht();vec3 q=p-vec3(ford(i)-d,-.04,HZ(i));q.x=-q.x;horseman(q,d,HORSE_GALLOP,1.,HS1(i),i==1?RIFLE:BARE);}
    }else if(SHOT==2)leader(faceTurn(p,TURN),F);
    else if(SHOT==3){
        vec3 q=p;q.xy=rot(G_AIM)*q.xy;leverGun(q);
        if(G_SPIN>0.){q=p-G_SHELL;q.xy=rot(G_SPIN*13.)*q.xy;put(sdLimb(q,vec3(-.17,0,0),vec3(.17,0,0),.085,.075),G_BRASS,q);}
    }
}
// Slope of the water. Each beat of the hooves, still a mile off, sends a ring out from
// the stones, and each one is stronger.
vec2 ripples(vec2 p){
    vec2 g=vec2(0),at=vec2(.05,.35);
    for(int i=0;i<4;i++){
        float t0=.22+.25*float(i),a=T-t0;if(a<0.)continue;
        vec2 d=p-at-vec2(.25*sin(float(i)*2.),.1);float r=length(d),front=a*2.4;
        float w=cos((r-front)*13.)*exp(-pow((r-front)*2.6,2.))*exp(-a*1.6);
        g+=d/r*w*(.05+.05*float(i));
    }
    return g;
}
// The moon lying on still water: level cuts across the lower half of it, short and thin
// near the middle, long and heavy towards us. P is a panel pixel from the moon's middle.
float lying(vec2 P,float t){
    float o=1.;
    for(int i=0;i<5;i++){
        float f=float(i),y=2.+7.2*f+.25*f*f+.8*sin(t*2.6+f*1.9),h=15.+4.5*f+3.*sin(t*1.9+f*2.4);
        vec2 e=P-vec2((mod(f,2.)<.5?-1.:1.)*(13.+1.5*f)+4.5*sin(t*1.5+f*2.1),y);
        float k=1.-e.x*e.x/(h*h);
        if(k>0.&&abs(e.y+.7*sin(e.x*.16+f+t*2.))<(.85+.30*f)*sqrt(k))o=0.;
    }
    return o;
}
// Water knocked out of the ford by a pair of hooves: a low fan of thick tongues swept back
// the way they came. Metres, x backwards, s 0..1 its life. 1 water, -1 nothing.
float spray(vec2 p,float px,float s,float size,float seed){
    if(s<=0.||s>=1.||abs(p.x)>1.6||p.y>size*1.7||p.y<-.2)return -1.;
    float up=sin(PI*pow(s,.55)),d=(length((p-vec2(.10*s,0.))*vec2(1.,3.4)/(size*(.45+.75*s)))-1.)*size*.2;
    for(int i=0;i<2;i++){                                // two plumes, thick where the hoof went in, curling over after her
        float f=float(i),r=hash(f+seed*13.),L=size*up*(1.+.35*r);
        vec2 b=vec2((f-.5)*.22*size,0.),k=(i==0?vec2(.05,.95):vec2(.70,.42))*L,e=(i==0?vec2(.80,1.12):vec2(1.55,.55))*L+vec2(.35*size*s,-.25*size*s*s);
        d=min(d,sdBez(vec3(p,0),vec3(b,0),vec3(b+k,0),vec3(b+e,0),size*.34*(1.-.5*s),max(size*.09,px*.9)));
    }
    for(int i=0;i<3;i++){                                // and the drops that leave it
        vec2 r=hash2(vec2(float(i)+.5,seed*13.));
        vec2 e=vec2((.25+.9*float(i)+.5*r.x)*size*s*1.5,size*(5.6*(.7+.4*r.y)*s*(1.-s)+.05));
        d=min(d,length((p-e)*vec2(1.,.8))-max(px*1.45,size*.09)*(1.-.25*s));
    }
    return d<0.?1.:-1.;
}
void shoot(vec2 uv){
    Cam c;vec3 l;
    if(SHOT==0){
        uv+=shake(.004,2.);
        // the last one reins in, a length and a half of it, and goes up
        float a=2.42,b=1.82,r=max(a-T,0.);RX=.55+(T<b?7.2*(b-T)+7.2*.5*(a-b):7.2*.5*r*r/(a-b));GAIT=ease(0.,.5,r);RK=ease(a-.02,a+.46,T);
        c=lens(vec3(0.,.35,-20.),vec3(0.,1.78,0),3.55+.25*U);
        vec3 rd=ray(c,uv);
        bsPx=footprint(20.);
        vec2 moon=vec2(.04,.03);
        INK=disc(uv,moon,.60+.02*U);
        // one long cloud lying across the face of it
        float y=uv.y-.345-.06*uv.x,n=noise(vec2(uv.x*2.2+T*.12,1.))+.35*noise(vec2(uv.x*6.+T*.2,5.));
        INK*=step(.0,abs(y+.04*(n-.6))-.056*(n-.10)*smoothstep(1.,.2,abs(uv.x-.18+.06*T)));
        float t=march(c.ro,rd,14.,40.);
        if(t>0.)INK=0.;
        return;
    }
    if(SHOT==1){
        if(T<T0){                                            // looking down into it
            uv+=shake(.004,3.);uv.x+=.036*ease(.16,-.45,uv.y)*sin(uv.y*34.+T*4.5+1.3*sin(uv.y*11.));
            c=lens(vec3(0.,1.05,-3.3),vec3(0.,-.24,0.),1.6);
            vec3 rd=ray(c,uv),m=normalize(vec3(.02,-c.f.y,c.f.z));
            float tw=-c.ro.y/rd.y;if(tw<0.)return;
            vec2 g=ripples((c.ro+rd*tw).xz);
            INK=step(acos(clamp(dot(reflect(rd,normalize(vec3(-g.x,1.,-g.y))),m),-1.,1.)),.33);
            INK*=lying((uv-vec2(.02,.0)+g*.35)/PIX*vec2(1.,-1.),T);
            // a hoof, for three frames
            float k=(T-T0)/.10,h=-.04-k*1.1;vec2 q=uv-vec2(.03-.25*k,h);q=rot(-.18)*q;
            float d=min(sdLimb(q,vec2(.02,.30),vec2(.10,1.2),.075,.10),sdLimb(q,vec2(.0,.12),vec2(.02,.30),.085,.085));
            d=min(d,max(sdLimb(q,vec2(-.02,-.06),vec2(.0,.12),.15,.09),-.08-q.y));
            INK*=1.-fxIn(d,PIX);
            return;
        }
        float w=T-T0;
        uv+=shake(.018,7.)+exp(-w*5.)*.030*vec2(sin(T*71.),cos(T*57.));
        c=lens(vec3(.1,.40,-3.9),vec3(-.05,1.13,0.),1.42,.03);
        vec3 rd=ray(c,uv);
        bsPx=footprint(3.6);bsCoat=1.;RIM=0.;
        // the moon stands on the water behind them, and lies on it in pieces
        vec2 at=vec2(-.16,.10);
        float tw=rd.y<0.?-c.ro.y/rd.y:-1.;INK=disc(uv,at,.56);
        if(tw>0.&&tw<60.){float hz=skyScreen(c,normalize(vec3(rd.x,0.,rd.z))).y,y=(hz-uv.y)/PIX;       // pixels under the horizon
            float k=floor(y/4.6),f=fract(y/4.6),r=hash(k+3.);
            INK=step(abs(uv.x-at.x+.10*(r-.5)+.03*sin(T*5.+k*2.)),(.52-.05*k)*(.72+.5*r))*step(.36,f+.10*sin(uv.x*9.+k*2.+T*3.));}
        for(int i=2;i>=0;i--)for(int k=0;k<4;k++){           // one low fan of water to each pair of feet
            vec4 h=strike(i,(k&1)*2,k>>1);float s=h.z/.50;if(s>1.||h.x<-3.2||h.x>1.5)continue;      // out in the dark it would only be a shape
            float z,px;vec2 q=fxCard(c,vec3(h.x+.22,-.02,h.y+.20),uv,z,px);
            float o=spray(q,px,s,.46*h.w,h.x);if(o>=0.){INK=o;DEPTH=z;}
        }
        float t=march(c.ro,rd,.6,9.);
        if(t>0.&&(tw<0.||t<tw)){DEPTH=t;ID=2.;INK=0.;}
        return;
    }
    if(SHOT==2){
        // he is a hat against the moon. Then the hat comes round and there is somebody under it.
        // The near eye has us before the head does. The other one never comes out
        // of the dark. Then the brim goes down an inch, and he goes on looking
        float turn=glide(.50,1.80,T),in_=T/SEC,sink=glide(1.95,2.65,T),foc=mix(2.75,4.60,ease(in_)*.6+.4*in_);
        uv+=shake(.004,1.2);
        F=face();TURN=mix(.10,.95,turn);F.yaw=.40*turn;F.pitch=mix(-.24+.08*glide(0.,.6,T),-.02,turn)-.13*sink;F.roll=.05*(1.-turn);
        F.gaze=vec2(min(1.57-TURN-F.yaw,.50)*glide(.70,.90,T),.02+.12*sink);F.brow=-.8;F.breath=.5+.5*sin(T*2.4);F.lid=.06+.36*sink;
        vec3 at=vec3(mix(-.36,.05,turn),mix(.10,-.12,in_),0);c=lens(at+vec3(0,-.5,-9.),at,foc,.03);
        vec3 rd=ray(c,uv);float az=mix(3.4,2.30,glide(.30,.95,turn));l=normalize(vec3(-cos(az),.05,-sin(az)));
        INK=disc(uv,vec2(.06,.04),.235*foc);
        float t=march(c.ro,rd,3.,14.);
        if(t>0.){
            vec3 p=c.ro+rd*t,n=normal(p,.004);DEPTH=t;INK=0.;
            if(M==L_RAG)INK=step(.30,dot(n,l))*step(.42,dot(n,-rd))*step(0.,ragFolds(Q))*step(mix(-.45,-3.,glide(.50,.72,turn)),Q.y);  // it slides down the rag
            else if(M==FEYE||M==L_FAR){
                bool far=M==L_FAR;vec3 q=normalize(Q);float a=q.x>0.?length(q.yz):9.;
                INK=max(step(.40,a)*(far?step(a,.74)*step(.06,q.z)*step(q.y,.03):1.),step(length(q.zy-vec2(.12,.10-.17*sink)),far?.11:.15)*step(0.,q.x));
                INK*=step(far?.80:.22,turn);SPECK=INK;
            }
        }
        return;
    }
    if(SHOT==3){
        // still. down. up, and the brass goes over. then the muzzle comes round to where they are
        float dn=.42,upp=.74,die=glide(1.0,1.55,T);
        G_LV=ease(dn,dn+.13,T)*(1.-ease(upp,upp+.12,T));G_LV+=.05*sin((T-dn-.13)*40.)*exp(-(T-dn-.13)*18.)*step(dn+.13,T)*step(T,upp);
        G_DOWN=G_LV>.25;
        G_AIM=.02-.10*ease(dn-.02,dn+.16,T)*(1.-ease(upp,upp+.16,T))+.09*glide(.95,1.45,T);
        G_SPIN=max(T-dn-.10,0.);G_SHELL=vec3(-.1-2.6*G_SPIN,.35+5.4*G_SPIN-7.5*G_SPIN*G_SPIN,-.25-.4*G_SPIN);
        uv+=shake(.004,3.)+.018*exp(-max(T-dn-.13,0.)*14.)*step(dn+.13,T)*vec2(0,1)+.022*exp(-max(T-upp-.12,0.)*14.)*step(upp+.12,T)*vec2(1,.3);
        float in_=glide(.9,2.1,T);
        c=lens(vec3(mix(.2,1.7,in_),-.10,-9.),vec3(mix(.15,1.9,in_),-.18,0),mix(2.75,3.1,in_),-.03);
        vec3 rd=ray(c,uv),fire=vec3(1.8,-2.6,-2.6)+.25*fxFireSway(T,3.);
        INK=0.;float t=march(c.ro,rd,6.,14.);
        if(t>0.){
            vec3 p=c.ro+rd*t,n=normal(p,.004);DEPTH=t;ID=float(M);
            vec3 v=normalize(fire-p),m=normalize(vec3(.35,.90,.30));
            float k=(1.-die)*flicker(T,3.)*1.25*dot(n,v)*shadow(p+n*.02,v,.04,4.,24.);
            float a=M==G_HAND?1.15:M==G_BRASS?3.:M==G_WOOD?.72:M==G_IRON?.95:.55;
            vec2 g=rot(G_AIM)*p.xy;
            if(M==G_IRON&&abs(g.x)<.94&&abs(g.y)<.32)a*=step(g.y,.10-.22*g.x)*(1.-step(abs(length((g-vec2(.42,-.10))*vec2(.55,1.))-.10),.028));
            INK=step(.5,k*a);
            RIM=n.y>.0?1.:0.;                               // the moon, along the top of everything
        }
        if(G_DOWN){
            vec2 e=toScreen(c,vec3(rot(-G_AIM)*vec2(.05,-.24),0)).xy;
            float h=leverHand((uv-e)/PIX*vec2(1.,-1.),.95*(1.-G_LV));if(h>=0.&&M!=G_WOOD&&!(M==G_IRON&&DEPTH<1e3)){INK=h;RIM=0.;ID=95.;DEPTH=8.;}
        }
        // what is left of the fire, and what it lets go of
        vec2 q=uv-vec2(.70,-.56);float h=.30*(1.-die);
        if(h>.03)fxOver(fxFlame(q,PIX,T,.34*(1.-.5*die),h,-.12,4.),1.);
        fxSpeck(fxSparks(q,PIX,T,1.0,.16,-.25,6,2.)*step(T,1.7),1.);
        INK*=step(T,SEC-.16);RIM*=step(T,SEC-.16);
        return;
    }
}
#include "head.glsl"
