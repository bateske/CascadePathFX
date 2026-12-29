//@ shot 3.2 sharp=.8 hold=.05
//@ shot 3.0 sharp=.8 hold=.08
//@ shot 2.2 sharp=.8 hold=.05 key=.1,-1
//@ shot 2.6 sharp=.8 hold=.05
//@ shot 3.4 sharp=.8 hold=.08
//@ shot 2.6 sharp=.8 hold=.05 key=-.4,1
//@ shot 2.2 sharp=.8 hold=.05
//@ shot 3.2 sharp=.8 hold=.05
//@ shot 3.0 sharp=.8 hold=.05
//@ shot 2.6 sharp=.8 hold=.05
// Screen tests for the company. 0 Jonah at sunrise, 1 Jonah by the fire, 2 Jonah in
// the storm, 3 Ida and the opening gate, 4 Ida falling asleep, 5 the rider,
// 6 the hunter, 7 Ada at the grave, 8 Jonah turns to us in the last sun, 9 Ida, front.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "faces.glsl"
Face F;float TURN;
void scene(vec3 p){
    vec3 q=faceTurn(p,TURN);
    if(SHOT<3||SHOT==8)jonah(q,F);
    else if(SHOT<5||SHOT==9)ida(q,F);
    else if(SHOT==5)rider(q,F);
    else if(SHOT==6)hunter(q,F);
    else ada(q,F);
}
void shoot(vec2 uv){
    F=face();TURN=0.;
    uv+=shake(.004,.8);
    vec3 l,at=vec3(0,-.18,0);float foc=3.6,amb=.03,on=1.,bg=0.,edge=0.;
    F.breath=.5+.5*sin(T*2.1);
    if(SHOT==0){
        // Before sunrise he is a hole in the sky. Then the light walks round his cheekbone.
        TURN=.12;F.lid=blink(T,1.1);F.pitch=.10*glide(1.6,2.7,T);F.gaze.y=.25*glide(1.4,1.9,T);
        float a=mix(3.05,2.42,ease(.2,3.1,T));l=normalize(vec3(-cos(a),.02+.16*U,-sin(a)));
        at=vec3(-.22,-.20,0);DRAB=0.;
        float h=-.30+.03*noise(uv.x*2.+3.),dawn=h+.16+1.0*ease(.0,.9,U);
        bg=step(h,uv.y)*step(uv.y+.10*noise(uv.x*2.3+T*.1),dawn);
        vec2 b=banks(uv-vec2(0,h),T*.02,2.,.38);bg*=1.-step(.5,b.x)*step(h+.12,uv.y);
    }else if(SHOT==1){
        TURN=.95+.05*sin(T*.7);F.lid=blink(T,1.7);F.gaze=vec2(.1,-.1);F.brow=-.3;F.pitch=-.05;
        l=normalize(vec3(-.35+.14*(noise(T*4.)-.5),-.42+.10*noise(T*5.+9.),-.8));
    }else if(SHOT==2){
        TURN=1.32;at=vec3(.0,.10,0);foc=8.6;F.wet=1.;F.brow=-.8;
        F.lid=.02+blink(T,.30)+.25*bump(.75,.8,1.1,1.3,T);F.gaze=vec2(.12*sin(T*2.),.0);
        l=normalize(vec3(-.55,.10,-.75));
        on=step(.70,T)*step(T,.80)+step(.90,T)*step(T,1.25)+step(1.55,T)*step(T,1.62);
    }else if(SHOT==3){
        TURN=1.05;F.pitch=.10+.12*glide(.2,1.8,T);F.gaze=vec2(0,.12+.15*glide(.5,1.4,T));F.lid=blink(T,.55);
        F.brow=.9*glide(.6,1.6,T);F.mouth=.9*glide(.9,1.8,T);at.y=-.14;foc=3.9;
        l=normalize(vec3(-.45,.12,-.8));edge=mix(-.75,1.3,glide(.1,2.2,T));
    }else if(SHOT==4){
        float s=glide(.5,2.6,T);
        TURN=1.12;F.pitch=-.16*s;F.roll=.10*s;F.lid=sat(.12+.45*bump(.3,.7,.9,1.2,T)+.95*glide(1.2,2.5,T));F.brow=.3;F.mouth=.12;
        F.gaze=vec2(0,-.15);at.y=-.16;foc=3.9;F.breath=.5+.5*sin(T*1.5);
        l=normalize(vec3(-.42+.14*(noise(T*4.)-.5),-.24+.12*noise(T*5.+9.),-.85));
    }else if(SHOT==5){
        TURN=1.05+.10*glide(.7,1.6,T);F.gaze=vec2(mix(-.45,.42,glide(.6,1.0,T)),.02);F.lid=blink(T,.35)+.18*glide(1.5,2.2,T);
        at=vec3(0,-.12,0);foc=4.0;l=normalize(vec3(-.35,-.02,-.85));
    }else if(SHOT==6){
        TURN=1.50;float in_=glide(.7,2.0,T);at=mix(vec3(.20,-.14,0),vec3(.27,-.03,0),in_);foc=mix(4.4,9.,in_);F.lid=.16*glide(.9,1.6,T)+blink(T,.5);F.brow=-.5;F.wink=ease(.1,.4,T);
        F.gaze=vec2(.03,.05);l=normalize(vec3(.60,.16,-.78));
    }else if(SHOT==8){
        TURN=.45;F.yaw=.75*glide(.7,2.0,T);F.gaze=vec2(mix(.0,.35,glide(.5,.9,T))-.3*glide(1.2,2.2,T),0);F.lid=.08+blink(T,.7);
        l=normalize(vec3(.80,.10,-.62));at=vec3(.05,-.18,0);
    }else if(SHOT==9){
        TURN=1.50;F.yaw=.08*sin(T*.9);F.lid=blink(T,.9)+blink(T,1.25);F.gaze=vec2(.25*sin(T*1.3),.05);F.brow=.4;F.mouth=.3;
        float a=mix(.1,1.35,glide(.0,2.4,T));l=normalize(vec3(-cos(a),.15,-sin(a)));at.y=-.12;foc=3.9;
    }else{
        TURN=1.02;F.pitch=-.10-.05*glide(.4,2.6,T);F.gaze=vec2(0,-.20);F.lid=.12+.88*bump(1.0,1.6,2.1,2.9,T);F.brow=.9;F.mouth=-.4;
        F.tear=ease(1.3,3.0,T);at=vec3(.05,-.16,0);foc=3.9;l=normalize(vec3(-.75,.16,-.5));CLOTHGLOW=.9;
    }
    faceLamp(l,TURN);
    Cam c=lens(at+vec3(0,SHOT==6?.30:0.,-9.),at,foc);
    vec3 rd=ray(c,uv);
    INK=bg;
    float t=march(c.ro,rd,3.,14.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.004);
        float sh=on*faceShadow(p,n,l,14.)*faceCrease(p,n,SHOT==3||SHOT==4||SHOT==9?.09:.16);
        if(SHOT==3)sh*=step(p.x-.25*p.y,edge);
        if(SHOT==5)sh*=step(abs(p.y+.01+.10*p.x),.19);
        ID=1.;DEPTH=t;RIM=SHOT==5?1.:SHOT==0?-1.:0.;
        if(SHOT==6){ID=M==FSTEEL||M==FSCARF?2.:1.;RIM=ID==2.?-1.:0.;}
        if(SHOT==2){ID=M==FFELT||M==FSTEEL?2.:1.;RIM=M==FFELT&&noise(p.x*2.7+4.)>.38?1.:0.;}
        INK=paintFace(n,rd,l,sh,footprint(t),amb);
        if(SHOT==5){
            vec3 l2=normalize(vec3(.95,.25,-.02));EYELIGHT=0.;
            if(M!=FEYE)INK=max(INK,paintFace(n,rd,l2,faceShadow(p,n,l2,14.),footprint(t),0.));
        }
    }
}
#include "head.glsl"
