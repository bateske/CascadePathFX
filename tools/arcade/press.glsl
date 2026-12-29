// The last page of every picture here. paint.py appends it.
uniform vec2 ORIGIN,CORNER;uniform float STEP,TILE;
void main(){
    vec2 s=vec2(gl_FragCoord.x,TILE-gl_FragCoord.y)+ORIGIN;      // samples, y down
    EDGE=0.;
    oInk=paint(CORNER+s*STEP);
    oDepth=EDGE;
}
