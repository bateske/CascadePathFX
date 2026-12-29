// 03 STOCKADE. Fear, then a light, then a door.
//  a  The storm shuts like a lid on the last of the day. They come in over the snow,
//     bent into the wind. The fort is a dead black shape until somebody hangs out a lamp.
//  b  From behind Ida, at her height. The gates part and a blade of light comes over
//     the ground to find her. A man with a lantern.
//  c  What it does to her face.
//@ shot 3.8 sharp=.9 hold=.06 key=-.6,.8
//@ shot 4.6 sharp=.9 hold=.05 key=0,1
//@ shot 2.8 sharp=.8 hold=.05
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "build.glsl"
#include "faces.glsl"
const int GROUND=80;
float X,OPEN;bool WALLS=true;
Face F;float TURN;
const vec3 LAMP=vec3(-6.5,2.5,-2.4);  // the yard fire, in fort space, which is also the world in b
const vec3 FORT_AT=vec3(-84.,1.0,-33.);const float BIG=1.4;

// They come in from the right and the road bends away, so the outfit is seen from the side and a little behind.
const float BEND=.42;                       // how far it has turned away from us
const vec3 WEST=vec3(-sin(BEND),0,-cos(BEND)),LEE=vec3(cos(BEND),0,-sin(BEND));   // the way they go, and the side we are on
vec3 TEAM;                                  // the wagon stands here
float yard(vec2 p){return .10*(noise(p*.55)-.5)+.03*(noise(p*1.9)-.5);}
float road(vec2 p){return (.35*(noise(p*.07+2.)-.5)+.08*(noise(p*.5)-.5))*smoothstep(-14.,-30.,p.x)+1.5*smoothstep(44.,20.,length(p-FORT_AT.xz-vec2(-12.,0.)));}
void scene(vec3 p){
    if(SHOT==0){
        put((p.y-road(p.xz))*.9,GROUND,p);
        {float d=D;int m=M;vec3 q=(p-FORT_AT)/BIG;D=1e4;fort(q,0.,T);put(sdBox(q-vec3(-1.5,1.7,0),vec3(.3,1.9,13.)),B_LOG,q);D*=BIG;if(d<D){D=d;M=m;Q=p;}}
        vec3 q=p-TEAM;q=vec3(dot(q,WEST),q.y,-dot(q,LEE));
        wagon(q,X,wagonSway(X+2.)*1.3,3.);
        ox(q-vec3(3.55,0,-.52),X,OX_STRAIN,.35,0.);                    // the near ox, and over his back the head and horns of the far one
        q-=vec3(4.05,0,.52);if(abs(q.x-.4)<2.2){float d=D;int m=M;vec3 k=Q;D=1e4;ox(q,X,OX_STRAIN,.1,1.3);D=max(D,.85-q.y);if(d<D){D=d;M=m;Q=k;}}
        company(p);
    }else if(SHOT==1){
        put((p.y-yard(p.xz))*.9,GROUND,p);
        company(p);
        if(WALLS){fort(p,OPEN,T);put(sdBox(p-vec3(-.12,.02,0),vec3(.12,.16,2.4)),B_LOG,p);}
    }else ida(faceTurn(p,TURN),F);
}
// ---- one take ----------------------------------------------------------
// The ray, the four taps of the normal and the walk to the lamp all go through a
// single call to map(), so the driver has to swallow the set only once.
struct Take{float t;vec3 p,n,l;float r,sh;int m;vec3 q;};
vec4 lampFor(vec3 p,vec3 n);              // direction and distance, w<0 leaves the shadow out
Take take(vec3 ro,vec3 rd,float tmin,float tmax,float e0){
    Take h;h.t=-1.;h.sh=1.;h.m=0;
    float t=tmin,s=0.,px=PIX/FOC*.12,e=0.;int stage=0,k=0;vec3 x=ro+rd*t,o;
    for(int i=0;i<380;i++){
        float d=map(x);
        if(stage==0){
            if(d<px*t*.5+1e-4){
                h.t=t;h.p=x;h.m=M;h.q=Q;h.n=vec3(0);stage=1;e=max(e0,footprint(t)*.06);x=h.p+e*vec3(1,-1,-1)*.5773;continue;
            }
            t+=d*.88;if(t>tmax||i>250)break;
            x=ro+rd*t;
        }else if(stage==1){
            vec3 v=k==0?vec3(1,-1,-1):k==1?vec3(-1,-1,1):k==2?vec3(-1,1,-1):vec3(1);
            h.n+=v*d;k++;
            if(k<4){v=k==1?vec3(-1,-1,1):k==2?vec3(-1,1,-1):vec3(1);x=h.p+e*v*.5773;continue;}
            h.n=normalize(h.n);M=h.m;Q=h.q;
            vec4 a=lampFor(h.p,h.n);h.l=a.xyz;h.r=abs(a.w);if(a.w<0.)break;
            stage=2;o=h.p+h.n*e*2.;s=max(e*3.,.02);x=o+h.l*s;
        }else{
            if(24.*d<.5*s){h.sh=0.;break;}
            s+=clamp(d,e,h.r*.12);if(s>h.r)break;
            x=o+h.l*s;
        }
    }
    M=h.m;Q=h.q;DEPTH=h.t<0.?1e4:h.t;return h;
}
vec4 lampFor(vec3 p,vec3 n){
    if(SHOT==0)return vec4(normalize(vec3(-.95,.16,-.42)),M==GROUND||M>=10?-1.:4.);
    if(SHOT==1){
        vec3 d=LAMP-p;float r=length(d);d/=r;WALLS=M!=GROUND;
        if(M==GROUND&&p.x>0.&&gateLight(p,OPEN,LAMP)<.5)return vec4(d,-r);
        castFor(p,d);return vec4(d,M>=10&&M<20||M==GROUND&&p.x<0.?-r:r);
    }
    return vec4(0,0,1,-1.);
}
// The leaves of the gate, for a point on them: metres along from the hinge, height, how far that
// leaf has swung, and which one, +1 on screen right.
vec4 leafAt(vec3 p){
    float f=p.z>0.?1.:-1.,w=bGateAngle(OPEN)*(f>0.?1.:.93);
    return vec4(dot(p.xz-vec2(.16,FORT_GATE*f),vec2(sin(w),-f*cos(w))),p.y,w,f);
}
// The yard fire looks through them while they are shut: a seam between every two planks, stopped by
// the rails, and the long gap under them. px one OLED pixel in metres. As they turn the thick planks
// close the seams from both ends.
bool leak(vec4 k,float px){
    float open=1.-ease(.10,.42,k.z);if(open<=0.||k.x<.12||k.x>1.98)return false;
    if(k.y<.40)return k.y<.18+1.15*px*open&&abs(k.x-1.05)<.93*open;
    float u=fract(k.x/.525+.5)-.5;
    return k.x>.3&&k.x<1.9&&abs(u)*.525<.66*px&&abs(k.y-1.95-.06*sin(k.x*5.+k.w))<(.92+.10*sin(k.x*9.+k.w))*open;
}
void shoot(vec2 uv){
    Take h;vec3 rd;Cam c;
    if(SHOT==0){
        X=T*.62;
        uv+=shake(.004,1.6);
        float dolly=.36*T;c=lens(vec3(14.2-T*.55,2.08,-1.7-dolly),vec3(-40.,6.93-.9*ease(U),-11.5-dolly),2.25);wgThru=1.15;
        rd=ray(c,uv);
        TEAM=vec3(-4.6,0,-1.55)+WEST*X;
        wgPx=bsPx=PEOPLE_PX=footprint(18.5);bPx=footprint(94.)/BIG;bsCoat=1.;
        // Jonah goes ahead, head down. Behind the wagon Ada has the child on the sheltered side of her.
        CASTN=3;
        float turn=atan(WEST.z,WEST.x),gust=.5+.5*sin(T*1.7+.6);
        Pose a=poseWalk(gait(WHO_JONAH,X,.56),.56);
        float sees=ease(2.05,2.7,T);                    // the lamp. He lifts his head
        a.lean+=.34+.06*gust-.16*sees;a.look.y=-.22+.40*sees;a.lag+=vec3(-.24-.05*sin(T*9.),.09,.04*sin(T*7.));a.hr=vec4(.30,.10,.02,0);
        CAST[0]=stage(WHO_JONAH,a,TEAM+WEST*6.1+LEE*.5,turn);
        vec3 at=TEAM-WEST*3.0+LEE*.35,ai=at-WEST*1.02+LEE*.10,hold=mix(at,ai,.52)+vec3(0,.78,0);
        a=poseWalk(gait(WHO_ADA,X,.56)+.3,.56);
        a.lean+=.27+.06*gust;a.look.y=-.12;a.lag+=vec3(-.26-.05*sin(T*8.+1.),.08,.04*sin(T*6.));
        CAST[1]=stage(WHO_ADA,a,at,turn);a.hl=vec4(into(CAST[1],hold),1.);CAST[1]=stage(WHO_ADA,a,at,turn);
        a=poseWalk(gait(WHO_IDA,X,.62)+.55,.62);
        a.hat=1.;a.lean+=.20+.08*gust;a.look.y=-.10;a.lag+=vec3(-.16-.05*sin(T*10.),.04,.04*sin(T*8.));
        CAST[2]=stage(WHO_IDA,a,ai,turn);a.hr=vec4(into(CAST[2],hold),1.);CAST[2]=stage(WHO_IDA,a,ai,turn);
        // The lid.
        float hz=skyScreen(c,normalize(vec3(-1,0,-.1))).y;
        float edge=hz+mix(.46,.325,ease(U))+.10*sin(uv.x*2.3+.8+T*.10)+.16*(fbm(vec2(uv.x*1.9-T*.10,3.),4)-.5);
        INK=step(uv.y,edge)*step(hz,uv.y);
        float v=uv.y-edge;                              // the last light catches the belly of it
        if(v>.05){float b=noise(vec2(uv.x*2.1-T*.16+7.3,v*15.-uv.x*.8+4.));INK=step(.70+.5*v+.35*smoothstep(.09,.05,v),b);}
        castFor(c.ro,rd);h=take(c.ro,rd,8.,140.,.004);
        vec2 g=vec2(uv.x,uv.y-hz)/PIX;                   // columns from the middle, rows over the horizon
        if(h.t<0.&&g.y<0.||h.t>0.&&(M==GROUND||M>=50)){
            // Snow, blown up a little against the palings. On the left the black bank they still have to come round.
            float bank=-36.-.55*g.y+4.*(noise(g.y*.21+4.)-.5)+1.5*(noise(g.y*.7)-.5),drift=1.0+.8*(noise(g.x*.13+2.)-.5);
            INK=g.y<drift?step(bank,g.x+3.*max(g.y,0.)):h.t<0.||M==GROUND?1.:0.;ID=M==GROUND?1.:4.;
        }else if(h.t>0.){
            INK=M==CANVAS||M==HOLLOW?paintWagon(h.n,rd,h.l,1.,footprint(h.t),0.):0.;ID=2.;
        }
        // Somebody hangs out a lamp.
        vec3 s=toScreen(c,FORT_AT+BIG*vec3(.6,2.35,.9));
        float on=ease(1.7,1.9,T);
        if(s.z<DEPTH+3.)INK=max(INK,on*disc(uv,s.xy,.030+.003*sin(T*7.)));
        s=toScreen(c,FORT_AT+BIG*vec3(0.,5.2,-11.9));          // and another, up in the blockhouse
        if(s.z<DEPTH+30.&&T>2.75&&sdBox(uv-s.xy,PIX*vec2(1.25,1.6))<0.)INK=1.;
    }else if(SHOT==1){
        OPEN=.022+.013*ease(.0,.30,T)+.92*glide(-.10,3.45,T);       // the bar is off, and the weight swings
        uv+=shake(.003,.8);
        c=lens(vec3(8.6-1.5*ease(-.25,1.2,U),.95,-.25),vec3(0.,1.95,.10),1.25);
        rd=ray(c,uv);bPx=footprint(7.6);PEOPLE_PX=footprint(3.5);
        CASTN=2;
        Pose a=poseStand(T+5.);a.look=vec3(-.50,.10+.20*ease(.9,2.5,T),.08);a.hat=1.;
        a.hl=vec4(.10,-.44,.20,0);a.hr=vec4(.02,-.48,-.17,0);a.elbow=.6;
        a.hip.x+=.05*ease(.9,2.1,T);a.lean+=.05*ease(.9,2.1,T);          // the light pulls at her
        CAST[0]=stage(WHO_IDA,a,vec3(3.7,0,-.30),PI);
        float w=ease(1.2,2.8,T),up=glide(1.9,3.0,T);
        a=poseWalk(gait(WHO_RIDER,w*1.5,.5),.5*(1.-ease(.8,1.,w)));
        a.hl=vec4(mix(vec3(.12,-.44,.10),vec3(.26,.24,.30),up),0);a.elbow=mix(.2,.6,up);a.look=vec3(-.1,-.10,0.);
        CAST[1]=stage(WHO_RIDER,a,vec3(-1.1+1.5*w,0,.80),-.10);
        vec2 g=(c.ro+rd*c.ro.x/-rd.x).zy;bool through=abs(g.x)<2.25&&g.y<4.7;   // looking in at the gate
        INK=1.;                                                  // the last of the day over the palings
        if(!through&&(g.y<3.38+.30*noise(g.x*2.3+5.)||abs(g.x)<2.9&&g.y<5.05))INK=0.;
        castFor(c.ro,rd);h=take(c.ro,rd,.8,60.,.004);
        if(h.t>0.){
            if(M==GROUND){
                INK=(h.p.x<0.?1.:gateLight(h.p,OPEN,LAMP))*h.sh;ID=1.;
                vec2 a=h.p.xz-LAMP.xz,b=CAST[1].at.xz-LAMP.xz;                 // the wedge ends at his shadow, one clean edge
                if(h.p.x>-.1&&a.x*b.y-a.y*b.x<0.)INK=0.;
            }
            else if(M>=10&&M<20){INK=M==PGLOW?1.:paintPerson(h.n,rd,h.l,step(.5,gateLight(h.p,OPEN,LAMP)),footprint(h.t),0.);ID=20.;
}
            else{INK=h.p.x<-1.?float(through):abs(h.p.z)<2.6?0.:0.;ID=2.;
                vec4 k=leafAt(h.p);
                if(abs(h.p.z)<2.6&&h.p.x>-.1&&k.x>0.&&k.x<2.2&&h.p.y<4.2){
                    if(leak(k,footprint(h.t)))INK=1.;
                    vec2 tip=toScreen(c,vec3(.16+2.1*sin(k.z),h.p.y,k.w*(FORT_GATE-2.1*cos(k.z)))).xy,post=toScreen(c,vec3(0,h.p.y,2.50)).xy;
                    if(k.w>0.&&h.p.y<3.15&&abs(uv.x-tip.x)<PIX*min(1.3,.45*(tip.x-post.x)/PIX)*ease(1.62,1.40,k.z))INK=1.;   // one lit edge as it swings past the fire
                }}
        }
        vec3 k=outof(CAST[1],handL(CAST[1])),v=toScreen(c,k-vec3(0,.30,0));   // his lantern
        if(through&&v.z<h.t+.6||h.t>0.&&h.p.x<1.5&&v.z<h.t+.6){
            vec2 q=(uv-v.xy)*rot(.12*sin(T*2.4))*v.z/1.25;
            if(sdBox(q,vec2(.22,.27))-.04<0.||abs(length(q-vec2(0,.33))-.13)<.05)INK=0.;
            if(sdBox(q,vec2(.085,.13))-.02<0.)INK=1.;
        }
    }else{
        F=face();TURN=1.05;
        uv+=shake(.004,.8);
        F.breath=.5+.5*sin(T*2.1);
        F.pitch=.10+.12*glide(.2,1.8,T);F.gaze=vec2(0,.12+.15*glide(.5,1.4,T));F.lid=blink(T,.55);
        F.brow=.9*glide(.6,1.6,T);F.mouth=.9*glide(.9,1.8,T);
        vec3 at=vec3(-.62,-.12,0),l=normalize(vec3(-.45,.12,-.8));float edge=mix(-.75,1.3,glide(.1,2.2,T));
        faceLamp(l,TURN);
        c=lens(at+vec3(0,0,-9.),at,3.75+.35*ease(-.2,1.2,U));rd=ray(c,uv);
        h=take(c.ro,rd,3.,14.,.004);
        if(h.t>0.){
            float sh=faceShadow(h.p,h.n,l,14.)*faceCrease(h.p,h.n,.09)*step(h.p.x-.25*h.p.y,edge);
            ID=1.;INK=paintFace(h.n,rd,l,sh,footprint(h.t),.03);
            // Her nose is a child's: skin, and one soft little shadow under the tip, heavier
            // on the side away from the lamp. Set by hand, in pixels from the tip.
            if(M==FSOFT){
                float lit=step(h.p.x-.25*h.p.y,edge);
                vec3 tip=vec3(.985,-.215,0)-vec3(-.22,-.85,0);tip.xy=tip.xy*rot(F.pitch);tip+=vec3(-.22,-.85,0);
                vec3 w=vec3(-cos(TURN)*tip.x+sin(TURN)*tip.z,tip.y,-sin(TURN)*tip.x-cos(TURN)*tip.z);
                vec2 g=(uv-toScreen(c,w).xy)/PIX;
                if(length((h.q-vec3(.86,-.20,.05))/vec3(.40,.27,.27))<1.)INK=lit;
                float jaw=h.q.y+.3*h.q.x;                                            // and a round chin
                if(length((h.q-vec3(.66,-.66,0))/vec3(.5,.20,.42))<1.&&jaw>-.605)INK=lit;
                if(jaw<-.605)INK=0.;
                if(sdBez(vec3(g,0),vec3(-2.4,-2.0,0),vec3(.2,-4.3,0),vec3(3.0,-1.8,0),.50,1.0)<0.)INK=0.;
            }
        }
    }
}
#include "head.glsl"
