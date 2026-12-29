//@ shot 1.0
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
float ground(vec2 p){return -9.;}
#include "beasts.glsl"
#include "build.glsl"
#include "fire.glsl"
#include "land.glsl"
#include "nature.glsl"
#include "people.glsl"
#include "wagon.glsl"
#include "wild.glsl"
#include "faces.glsl"
Face F;
void scene(vec3 p){vec3 q=faceTurn(p,1.);jonah(q,F);}
void shoot(vec2 uv){F=face();HEADS=.1;
 Cam c=lens(vec3(0.,-.018,-.9),vec3(0.,-.018,0),3.6);vec3 rd=ray(c,uv),l=normalize(vec3(-.35,-.4,-.8));
 float t=march(c.ro,rd,.3,1.6);if(t>0.){vec3 p=c.ro+rd*t,n=normal(p,.0004);INK=paintFace(n,rd,l,faceShadow(p,n,l,14.)*faceCrease(p,n,.16),footprint(t),.03);}}
#include "head.glsl"
