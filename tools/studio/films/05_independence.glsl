// INDEPENDENCE ROCK. A family leaves its name on the world.
//@ shot 4.6 sharp=.9 hold=.06 key=-.8,.6
//@ shot 4.4 sharp=.9 hold=.06 key=-.8,.6
#include "core.glsl"
// ---- hands ---------------------------------------------------------------
// Drawn in ink on the picture plane, in panel pixels. Everything returns a distance,
// below 0 is lit. The rock is black, so the shadow side of a hand is simply not there.
float box(vec2 p,vec2 b,float r){return sdBox(p,b-r)-r;}
float cutout(float d,float line){return max(d,-line);}           // a black line drawn into a white shape
// The chisel stands on its edge at the origin and rises along +y.
float chisel(vec2 q){
    float d=min(sdLimb(q,vec2(-.5,.4),vec2(0.,6.),.6,1.9),box(q-vec2(0.,21.),vec2(2.,17.),.4));
    return min(d,box(q-vec2(0.,38.4),vec2(3.3,1.9),1.1));         // the head, mushroomed by a thousand blows
}
// The mason's left hand round it. Four fingers across the steel, the forearm away to the right.
float fist(vec2 q){
    float d=smin(sdLimb(q,vec2(10.,24.5),vec2(24.,17.5),5.2,5.),sdLimb(q,vec2(10.,16.5),vec2(24.,15.5),5.0,5.),4.);
    for(int i=0;i<4;i++){
        float f=float(i),y=26.6-5.0*f,r=1.75-.10*f;vec2 a=vec2(-3.9+.25*f*f*.6,y-.9),b=vec2(3.5,y+.2);
        d=min(d,min(sdLimb(q,a,b,r,r+.05),sdLimb(q,b,vec2(10.,y-.6),r+.05,2.2)));
    }
    for(int i=0;i<3;i++){float f=float(i),y=24.0-5.0*f;d=cutout(d,sdLimb(q,vec2(-6.,y-.9),vec2(9.6-.8*f,y-.2-.3*f),1.2,.4));}
    d=min(d,cutout(sdLimb(q,vec2(9.,28.8),vec2(-1.4,31.0),2.3,1.6),1.));                                   // the thumb, on top
    return smin(d,sdLimb(q,vec2(22.,16.5),vec2(40.,11.),4.9,6.2),3.);
}
float cuff(vec2 q){                                              // sleeve turned back over the forearm
    vec2 a=vec2(37.,11.9),x=normalize(vec2(1.,-.32));vec2 p=q-a;p=vec2(dot(p,x),dot(p,vec2(-x.y,x.x)));
    float d=box(p-vec2(3.2,0.),vec2(3.2,9.3),1.4);
    float up=box(p-vec2(30.,0.),vec2(22.,8.2),1.);
    up=cutout(up,sdLimb(p,vec2(13.,9.),vec2(20.,-5.),1.3,.4));
    return min(d,up);
}
// The maul. Its face is at the origin and looks down -y, the handle runs off to the right.
float maul(vec2 q){
    float d=box(q-vec2(0.,7.6),vec2(6.4,7.6),1.6);
    d=cutout(d,abs(q.y-3.1)-.55);d=cutout(d,abs(q.y-12.1)-.55);    // two iron bands
    return min(d,sdLimb(q,vec2(6.,7.6),vec2(60.,9.5),1.7,2.1));
}
// A child's right hand. The fingertip is at the origin and points along +x.
float smallHand(vec2 q){
    float d=smin(sdLimb(q,vec2(-14.5,-3.6),vec2(-19.5,-5.2),5.6,5.4),sdLimb(q,vec2(-10.8,-4.6),vec2(-12.,-8.6),2.5,2.4),1.5);
    d=min(d,sdLimb(q,vec2(-2.,0.),vec2(-11.5,-.4),1.95,2.4));                       // the finger that reads
    d=cutout(d,sdLimb(q,vec2(-7.,-2.9),vec2(-14.8,-2.7),.85,.35));                   // the others, curled away
    d=cutout(d,sdLimb(q,vec2(-7.,-6.8),vec2(-14.2,-6.0),.80,.30));
    d=cutout(d,sdLimb(q,vec2(-8.,-10.6),vec2(-14.4,-9.0),.80,.30));
    return min(d,cutout(sdLimb(q,vec2(-17.5,.6),vec2(-10.6,4.3),2.2,1.8),1.));     // thumb
}
float smallSleeve(vec2 q){                                       // cut for an older sister, it comes down over the wrist
    vec2 a=vec2(-21.5,-5.6),x=normalize(vec2(-1.,-.30));vec2 p=q-a;p=vec2(dot(p,x),dot(p,vec2(-x.y,x.x)));
    float w=7.+.10*p.x+.8*sin(p.x*.35+.8),d=max(abs(p.y)-w,-p.x+.05*p.y*p.y*.35);
    d=cutout(d,sdLimb(p,vec2(5.,-8.5),vec2(11.,1.5),1.2,.35));
    return cutout(d,sdLimb(p,vec2(15.,9.5),vec2(20.,-2.),1.3,.35));
}
// ---- cut letters -----------------------------------------------------------
// Wedge strokes, as a chisel leaves them: narrow in the middle, wide at both
// ends, heavier where they lie across the light. Cells are 1 wide and 1.4 tall.
const vec2 GRAZE=vec2(-.78,.62);
float ctCut(vec2 p,vec2 a,vec2 b,float w){
    vec2 q=p-a,d=b-a;float L=length(d),h=sat(dot(q,d)/dot(d,d));d/=L;
    w*=.80+.45*abs(d.x*GRAZE.y-d.y*GRAZE.x);
    float e=abs(2.*h-1.);
    return length(q-d*L*h)-w*(.85+.75*e*e*e*smoothstep(.3,.9,L));
}
float ctGlyph(vec2 p,int c,float w){
    float d=9.;
#define S(a,b,c,e) d=min(d,ctCut(p,vec2(a,b),vec2(c,e),w))
    if(c==73){S(.5,0.,.5,1.4);}                                                                      // I
    else if(c==68){S(.08,0.,.08,1.4);S(.08,1.4,.62,1.28);S(.62,1.28,.95,.75);S(.95,.75,.62,.14);S(.62,.14,.08,0.);}   // D
    else if(c==65){S(.0,0.,.5,1.42);S(.5,1.42,1.,0.);S(.2,.48,.8,.48);}                              // A
    else if(c==49){S(.18,1.10,.55,1.42);S(.55,1.42,.55,0.);}                                         // 1
    else if(c==52){S(.72,0.,.72,1.42);S(.72,1.42,.02,.45);S(.02,.45,1.02,.45);}                      // 4
    else if(c==79){S(.5,1.4,.95,.75);S(.95,.75,.48,.0);S(.48,.0,.05,.65);S(.05,.65,.5,1.4);}         // O
    else if(c==82){S(.05,0.,.05,1.4);S(.05,1.4,.85,1.08);S(.85,1.08,.05,.70);S(.05,.70,.9,0.);}      // R
    else if(c==69){S(.05,0.,.05,1.4);S(.05,1.4,.9,1.4);S(.05,.72,.7,.72);S(.05,0.,.9,0.);}           // E
    else if(c==78){S(.05,0.,.05,1.4);S(.05,1.4,.92,0.);S(.92,0.,.92,1.4);}                           // N
    else if(c==77){S(.0,0.,.05,1.4);S(.05,1.4,.5,.5);S(.5,.5,.95,1.4);S(.95,1.4,1.,0.);}             // M
    else if(c==76){S(.1,1.4,.1,0.);S(.1,0.,.9,0.);}                                                  // L
    else if(c==84){S(0.,1.4,1.,1.4);S(.5,1.4,.5,0.);}                                                // T
    else if(c==83){S(.9,1.25,.35,1.4);S(.35,1.4,.1,1.);S(.1,1.,.9,.45);S(.9,.45,.55,0.);S(.55,0.,.05,.15);} // S
    else if(c==74){S(.8,1.4,.8,.3);S(.8,.3,.45,0.);S(.45,0.,.08,.3);}                                // J
    else if(c==72){S(.05,0.,.05,1.4);S(.95,0.,.95,1.4);S(.05,.72,.95,.72);}                          // H
#undef S
    return d;
}
// The 8 is the last thing he cuts. k 0..1 is how much of it is there.
const vec2 EIGHT[13]=vec2[13](vec2(.50,.76),vec2(.84,.96),vec2(.84,1.24),vec2(.50,1.42),vec2(.16,1.24),vec2(.16,.96),vec2(.50,.76),vec2(.93,.52),vec2(.90,.18),vec2(.50,.0),vec2(.08,.18),vec2(.07,.52),vec2(.50,.76));
vec2 eightAt(float k){float u=sat(k)*12.;int i=min(int(u),11);return mix(EIGHT[i],EIGHT[i+1],u-float(i));}
float ctEight(vec2 p,float k,float w){
    float d=9.,u=sat(k)*12.;
    for(int i=0;i<12;i++){float f=sat(u-float(i));if(f<=0.)break;d=min(d,ctCut(p,EIGHT[i],mix(EIGHT[i],EIGHT[i+1],f),w));}
    return d;
}
// ---- first shot ------------------------------------------------------------
float CUTK,HIT;
const float LH=.066;                                    // metres to one letter cell
vec2 cell(vec2 p,float x,float y,float tilt){p-=vec2(x,y);p=rot(tilt)*p;return p/LH;}
float inscription(vec2 p){                              // distance in cells to the cuts
    const float w=.088;float d=9.;
    d=min(d,ctGlyph(cell(p,-.140,.012,.03),73,w));
    d=min(d,ctGlyph(cell(p,-.062,.016,-.02),68,w));
    d=min(d,ctGlyph(cell(p,.026,.010,.01),65,w));
    d=min(d,ctGlyph(cell(p,-.126,-.110,-.03),49,w));
    d=min(d,ctEight(cell(p,-.063,-.106,.02),1.,w));
    d=min(d,ctGlyph(cell(p,.014,-.110,.03),52,w));
    d=min(d,ctEight(cell(p,.097,-.107,-.02),CUTK,w));
    return d;
}
vec2 lastEight(vec2 g){return vec2(.097,-.107)+rot(.02)*(g*LH);}
// ---- second shot -----------------------------------------------------------
float brow(float x){return -(x<0.?.040:.066)*x*x+.16*(noise(x*.7+5.)-.5)+.05*(noise(x*2.3+1.)-.5)-.24*smoothstep(3.30,3.42,x)-.20*smoothstep(-3.5,-3.62,x);}   // sheets have slid off both flanks
float name(vec2 w,vec2 at,float s,float tilt,ivec4 a,ivec4 b,float px){
    vec2 q=rot(tilt)*(w-at)/s;if(q.y<-.4||q.y>1.8||q.x<-.4||q.x>9.4)return 9.;
    float d=9.,wd=max(.075,.62*px/s);
    for(int i=0;i<8;i++){
        int k=i<4?a[i]:b[i-4];if(k==0)break;
        float wide=k==77?1.55:1.;
        vec2 g=q;g.y+=.14*(hash(float(i)+at.x*7.)-.5);
        if(g.x>-.3&&g.x<wide+.3){g.x/=wide;d=min(d,ctGlyph(g,k,k==77?wd*.70:wd*.85));}
        q.x-=wide+.56;
    }
    return d*s;
}
float names(vec2 w,float px){
    vec2 q=w;q.y+=.036*q.x*q.x*smoothstep(1.,2.4,abs(q.x));    // rows follow the back of the rock
    float d=inscription((w-vec2(-.10,-1.23))/6.1)*6.1*LH;
    const ivec4 O=ivec4(0);
    d=min(d,name(q,vec2(-3.90,-.83),.325,.05,ivec4(74,79,78,65),ivec4(72,0,0,0),px));      // JONAH
    d=min(d,name(q,vec2(1.50,-1.64),.35,.05,ivec4(78,69,76,76),O,px));                   // NELL
    d=min(d,name(q,vec2(1.42,-.84),.35,.04,ivec4(65,68,65,0),O,px));                     // ADA
    d=min(d,name(q,vec2(-3.98,-1.44),.325,-.04,ivec4(69,77,77,69),ivec4(84,0,0,0),px));   // EMMET
    return d;
}
// Ida on top of it all, in profile, facing west. Panel pixels as she is in the last
// picture, y up, the rock at y=0. up lifts her chin and the flower.
float seated(vec2 q,float up){
    float br=.25*sin(T*2.),sw=.5*sin(T*1.3);
    float d=min(sdLimb(q,vec2(.4,0.),vec2(-.2,9.2+br),4.9,2.3),sdLimb(q,vec2(-2.,1.6),vec2(-8.6,1.2),2.5,1.7));
    d=min(d,sdLimb(q,vec2(-8.8,.6),vec2(-10.6,2.0),1.5,1.4));                   // boots too big for her
    vec2 hd=vec2(-.4+.5*up,13.9+br),n=vec2(cos(.55*up-.12),sin(.55*up-.12));
    d=min(d,min(length(q-hd)-3.7,sdLimb(q,hd,hd+vec2(-n.x,n.y)*4.3,1.6,.55)));       // the nose finds the star
    vec2 a=hd+vec2(2.6,-1.4),b=vec2(5.4+.4*sw,9.6),c=vec2(5.6+sw,5.4);
    d=min(d,min(sdLimb(q,a,b,1.35,1.2),sdLimb(q,b,c,1.2,.8)));d=min(d,length(q-c-vec2(0.,-.9))-1.25);     // the braid and its ribbon
    vec2 h=vec2(-7.4,9.4+1.2*up);d=min(d,sdLimb(q,vec2(-1.2,8.6),h,1.5,1.1));
    vec2 f=h+vec2(-3.0+.3*sw,5.0);d=min(d,sdSeg(q,h,f)-.62);
    vec2 e=q-f;float r=length(e),g=atan(e.y,e.x)+.3+.1*sw;
    return max(min(d,r-3.6-.75*cos(5.*g)),1.5-r);                                 // five petals round a light
}
void shoot(vec2 uv){
    Cam c;vec3 rd;
    if(SHOT==0){
        const float S0=.42,S1=1.02,S2=1.62;             // three blows
        float t0=T<S1?S0:T<S2?S1:S2,since=T-t0;
        CUTK=.60+.13*ease(0.,.10,T-S0)+.13*ease(0.,.10,T-S1)+.14*ease(0.,.10,T-S2);
        HIT=since>0.?exp(-since*16.):0.;
        uv+=shake(.003,.8)+vec2(.006,-.004)*HIT;
        float dr=glide(1.5,3.3,T),bk=glide(3.45,5.5,T);        // the pull back starts here and goes on after the cut
        vec2 at=mix(vec2(.118,-.002),vec2(-.048+.022*bk,-.003),dr);
        c=lens(vec3(at+vec2(.03,-.05)*(1.-dr),-1.2),vec3(at,0.),5.0+.25*dr-.80*bk);rd=ray(c,uv);
        // The rock is a black wall and the light rakes across it, so all that shows is what was cut.
        vec2 w=(c.ro-rd*c.ro.z/rd.z).xy;
        INK=inscription(w)<0.?1.:0.;
        float gone=glide(1.95,2.75,T),sc=c.foc/5.;
        vec2 px=uv/PIX,tip=toScreen(c,vec3(lastEight(eightAt(CUTK)),0.)).xy/PIX;
        if(gone<1.){
            vec2 q=rot(-.24-.10*gone)*(px-tip-vec2(76.,-8.)*gone)/sc;q.y+=.9*HIT;
            // The maul swings about his other hand, hangs a moment, falls fast.
            float ph=T<S0?(T-S0+.6)/.6:T<S1?(T-S0)/.6:T<S2?(T-S1)/.6:(T-S2)/.6;
            float up=T>S2?ease(0.,.8,ph):ph<.62?ease(0.,.55,ph):1.-pow((ph-.62)/.38,2.2);
            vec2 piv=vec2(54.,46.),m=rot(-.40*up)*(q-piv)+piv-vec2(0.,40.4);
            float dm=maul(m),df=fist(q),dc=cuff(q),ds=chisel(q);
            float near=min(min(dm,df),min(dc,ds));
            if(near<1.6)INK=0.;                                  // black round all of it, so that it stands off the letters
            if(ds<0.&&df>1.3)INK=1.;
            if(df<0.&&dc>1.4)INK=1.;
            if(dc<0.)INK=1.;
            if(dm<0.)INK=1.;
        }
        // Her hand. One finger down the letter, and it is out of the picture before the cut.
        float come=glide(2.1,2.9,T)*(1.-glide(3.88,4.52,T)),tr=ease(2.95,4.02,T);
        if(come>0.){
            vec2 at=toScreen(c,vec3(-.107,mix(.092,.024,tr),0.)).xy/PIX+vec2(-46.,-30.)*(1.-come);
            vec2 q=rot(.66-.12*tr)*(px-at)/sc;
            float dh=smallHand(q),dl=smallSleeve(q);
            if(min(dh,dl)<1.5)INK=0.;
            if(dh<0.&&dl>1.4)INK=1.;
            if(dl<0.)INK=1.;
        }
        // Chips.
        vec2 a=tip*PIX;float age=T-t0;
        if(age>0.&&INK<.5)for(int i=0;i<6;i++){
            float f=float(i)+t0*31.;vec2 r=hash2(vec2(f,3.)),v=vec2(-.95+.9*r.x,2.0+1.5*r.y);
            float u=age+.045;vec2 q=a+v*u-vec2(0,5.)*u*u,k=normalize(v-vec2(0,10.)*u);
            float d=sdSeg(uv,q-k*PIX*1.2,q+k*PIX*(.2+1.4*r.y))-PIX*(.7+.5*r.x);
            if(d<0.){INK=1.;SPECK=1.;}
        }
        return;
    }
    if(SHOT==1){
        // The same cut letters. Then all the others. Then who is sitting over them.
        CUTK=1.;float go=glide(-.5,3.5,T),W=1.75*pow(4.36/1.75,go)*(1.+.025*U);
        vec2 ctr=mix(vec2(-.02,-1.27),vec2(.22,-.02),glide(-.3,3.6,T));
        uv+=shake(.002,.7);
        vec2 w=ctr+uv*W;float px=W*PIX;
        // Sky. The last light lies along the horizon and is going.
        float glow=2.1-.62*ease(.30,1.,U);
        float cl=fbm(vec2(w.x*.35-T*.03,w.y*2.2),3)-.5;
        float dusk=glow+.12*sin(w.x*.9+.6)-w.y-cl*.62;INK=step(0.,dusk);
        vec2 sv=uv+floor(vec2(ctr.x*.10,ctr.y*.10)/PIX)*PIX;
        if(dusk<-3.*px){float h=hash(floor(sv/PIX)+91.);if(h<.018*ease(.60,1.1,U)){INK=1.;SPECK=1.;}}
        // The rock and everybody who came by it.
        float top=brow(w.x);
        if(w.y<top){SPECK=0.;INK=names(w,px)<0.?1.:0.;}
        vec2 seat=vec2(-.10,brow(-.1)-.03);
        if(seated((w-seat)/px*(W/4.47),glide(2.4,3.4,T))<0.){INK=0.;SPECK=0.;}
        // The star she has been waiting for.
        vec2 q=floor((uv-vec2(-.44,.415))/PIX+.5);float tw=T-2.35;
        if(tw>0.){float l=abs(q.x)+abs(q.y);if(l<.5||(l<1.5&&tw>.12)||(q.x*q.y==0.&&l<2.5&&(tw<.45&&tw>.2))){INK=1.;SPECK=1.;}}
        return;
    }
}
#include "head.glsl"
