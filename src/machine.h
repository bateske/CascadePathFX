// Hardware boundary. The same game and compositor are built into the test driver.
#pragma once
#include <stdint.h>
#include <string.h>
#include "assets.h"
#ifdef HOST
#include <stdio.h>
#include <assert.h>
#define PROGMEM
#define memcpy_P memcpy
#define pgm_read_byte(x) (*(x))
#define pgm_read_word(x) (*(x))
#define A_BUTTON 1
#define B_BUTTON 2
#define LEFT_BUTTON 4
#define RIGHT_BUTTON 8
#define UP_BUTTON 16
#define DOWN_BUTTON 32
static uint8_t screen[1024], storage[16777216];
static uint32_t saveBase=0xffe000;
static bool muted;
static void fetch(uint32_t p,void *dst,uint16_t n){
    assert(n && p+n<=sizeof storage);
    memcpy(dst,storage+p,n);
}
static void record(uint32_t p,void *src,uint8_t n){
    assert(p>=saveBase && p+n<=sizeof storage);
    if(!(p&4095)) memset(storage+p,255,4096);
    memcpy(storage+p,src,n);
}
static void mute(){muted=!muted;}
#else
#include <Arduboy2.h>
#include <util/atomic.h>
static Arduboy2Base ard;
static uint8_t *const screen=ard.getBuffer();
static uint32_t dataBase,saveBase;
static void mute(){ ard.audio.toggle(); }
#ifdef CART_CS_HWB
#define FX_PORT PORTE
#define FX_DDR DDRE
#define FX_BIT PE2
#else
#define FX_PORT PORTD
#define FX_DDR DDRD
#define FX_BIT PD1
#endif
static inline void deselect(){FX_PORT|=_BV(FX_BIT);}
static inline uint8_t spi(uint8_t v){
    SPDR=v;
    asm volatile("nop");
    while(!(SPSR&_BV(SPIF))){}
    return SPDR;
}
static void command(uint8_t op){
    FX_PORT&=~_BV(FX_BIT);
    spi(op);
}
static void address(uint8_t op,uint32_t p){
    command(op);
    spi(p>>16);spi(p>>8);spi(p);
}
static void fetch(uint32_t p,void *out,uint16_t n){
    address(3,dataBase+p);
    uint8_t *s=(uint8_t*)out;
    do *s++=spi(0); while(--n);
    deselect();
}
static void enableWrite(){
    command(6);deselect();
}
static void ready(){
    command(5);
    while(spi(0)&1){}
    deselect();
}
static void record(uint32_t p,void *src,uint8_t n){
    p+=dataBase;
    if(!(p&4095)){
        enableWrite();address(0x20,p);deselect();ready();
    }
    enableWrite();address(2,p);
    uint8_t *s=(uint8_t*)src;
    do spi(*s++);while(--n);
    deselect();ready();
}
static uint32_t vectorPage(uint8_t offset,uint16_t fallback){
    if(pgm_read_word_near(offset)==0x9518)
        fallback=(uint16_t(pgm_read_byte_near(offset+2))<<8)|pgm_read_byte_near(offset+3);
    return uint32_t(fallback)<<8;
}
static void show(){
    CS_PORT &= ~_BV(CS_BIT);
    ard.display();
    CS_PORT |= _BV(CS_BIT);
}
static bool cartridge(){
    deselect();FX_DDR|=_BV(FX_BIT);
    command(0xab);deselect();delayMicroseconds(10);
    dataBase=vectorPage(0x14,DATA_PAGE);
    uint32_t saves=vectorPage(0x18,0xffe0);
    saveBase=saves-dataBase;
    uint32_t magic;
    fetch(0,&magic,4);
    return magic==ASSET_TAG && saveBase>=DATA_BYTES && !(saves&4095) &&
        saves<=0xffe000UL && saves>dataBase &&
        (pgm_read_word_near(0x14)!=0x9518 || pgm_read_word_near(0x18)==0x9518);
}
// 128 samples per half-ring at 8 kHz. One logic step per two refills.
static uint8_t pcm[256];
static volatile uint8_t cursor;
ISR(TIMER3_COMPA_vect){ OCR4A=pcm[cursor++]; }
static void startTimers(){
    memset(pcm,128,sizeof pcm);
    ATOMIC_BLOCK(ATOMIC_RESTORESTATE){
        TCCR4B=0;
        TCCR4A=_BV(COM4A0)|_BV(PWM4A);
        TCCR4C=TCCR4D=TCCR4E=0;
        TC4H=0;OCR4C=255;
        TC4H=0;OCR4A=128;
        TC4H=0;TCNT4=0;
        TCCR4B=_BV(CS40);
        TCCR3B=TCCR3A=0;
        TCNT3=0;OCR3A=1999;
        TIFR3=_BV(OCF3A);TIMSK3=_BV(OCIE3A);
        TCCR3B=_BV(WGM32)|_BV(CS30);
    }
}
#endif

struct Track { uint32_t pos,limit; };
static Track tune, cue;
static uint8_t song=255;
static void play(uint8_t id){
    if(id==song)return;
    song=id;
    fetch(MUSIC+id*8,&tune,8);
}
static void effect(uint8_t id){fetch(MUSIC+id*8,&cue,8);}
static void refill(uint8_t *dst){
    if(tune.pos>=tune.limit)fetch(MUSIC+song*8,&tune,8);
    fetch(tune.pos,dst,128);
    tune.pos+=128;
    if(cue.pos<cue.limit){
        uint8_t fx[128];
        fetch(cue.pos,fx,128);
        cue.pos+=128;
        for(uint8_t i=0;i<128;i++)dst[i]=(dst[i]+fx[i])/2;
    }
}
