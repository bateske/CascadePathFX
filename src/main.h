#ifndef HOST
void setup(){
    ard.boot();
    ard.flashlight();
    ard.audio.begin();
    CS_PORT|=_BV(CS_BIT);
    if(!cartridge()){
        memset(screen,0,1024);
        game::print(AT(6,3),"MISSING FX DATA");
        game::print(AT(2,4),"INSTALL MATCHING PACKAGE");
        show();
        for(;;)ard.idle();
    }
    game::title();
    startTimers();
}
void loop(){
    static uint8_t last;
    uint8_t half=cursor&128;
    if(half==last){ard.idle();return;}
    last=half;
    // Buttons first: what they set off is heard in the very next half-ring.
    if(half)game::update(ard.buttonsState());
    refill(pcm+(128-half));
    if(half){
        game::draw();
        show();
    }
}
#endif
