// HEAD. Include last. Calls the film's `void shoot(vec2 uv)`, which leaves its
// result in INK, SPECK, ID, RIM and DEPTH. GAIN and LIFT expose the plate, then
// the cut makes every sample pure black or pure white.
uniform float GAIN,LIFT;
void main(){
    vec2 uv=(gl_FragCoord.xy-RES*.5)*PIX/8.;   // the same scale for films, loops and sprites
    INK=0.;GRAIN=0.;SPECK=0.;ID=0.;RIM=0.;DEPTH=1e4;
    shoot(uv);
    oInk=vec4(step(.5,INK*GAIN+LIFT),SPECK,ID,RIM);oDepth=DEPTH;
}
