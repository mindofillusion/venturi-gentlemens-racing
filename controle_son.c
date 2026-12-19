/* Run the actual M1 opcodes on the Geolith Z80 core, checking the port trace. */
#include "z80.h"
#include <stdlib.h>
#include <string.h>
#include <assert.h>
static uint8_t mem[65536], events[256], addr[2];
static int n;
static uint8_t rd(void* u,uint16_t a){return mem[a];}
static void wr(void* u,uint16_t a,uint8_t v){assert(a>=0xf800);mem[a]=v;}
static void out(z80*z,uint16_t p,uint8_t v){
    p&=255;
    assert(p>=4 && p<=7);
    if(!(p&1)){addr[(p-4)/2]=v;return;}
    assert(n<250);
    events[n++]=p-5;events[n++]=addr[(p-5)/2];events[n++]=v;
}
static unsigned run(z80*z,uint16_t pc){
    n=0;z->sp=0xffee;mem[0xffee]=mem[0xffef]=0xff;z->pc=pc;
    unsigned t=0;
    while(z->pc!=0xffff){t+=z80_step(z);assert(t<66816);}
    assert(z->sp==0xfff0);return t;
}
int main(int argc,char**argv){
    assert(argc==4);
    FILE *rom=fopen(argv[1],"rb");assert(rom);
    fseek(rom,0x921000,SEEK_SET);assert(fread(mem,1,32768,rom)==32768);fclose(rom);
    z80 z;z80_init(&z);z.read_byte=rd;z.write_byte=wr;z.port_out=out;
    for(int id=0;id<2;id++){
        memset(mem+0xfa00,0xa7,1024);
        FILE *ref=fopen(argv[id+2],"rb");assert(ref);
        z.a=0x36+id;
        unsigned start=run(&z,0x8e9);
        assert(mem[0xf823]==0xfe);
        int expected,rows=0,total=0;
        unsigned max=0;long sum=0;
        while((expected=fgetc(ref))!=EOF){
            unsigned cost=run(&z,0x9bf);
            if(cost>max)max=cost;
            sum+=cost;
            if(3*expected!=n){printf("row %d count %d want %d\n",rows,n/3,expected);return 1;}
            for(int j=0;j<n;j++)if(events[j]!=fgetc(ref)){printf("row %d event byte %d\n",rows,j);return 2;}
            rows++;total+=n/3;
        }
        assert(rows==(id?9433:9625));
        fclose(ref);
        z.a=0x15;run(&z,0x8e9);assert(mem[0xf823]==0xff);
        run(&z,0x9bf);assert(n==0);
        printf("%d OK ticks %d writes %d start %u cycles avg %.1f peak %u\n",id+1,rows,total,start,(double)sum/rows,max);
    }
    return 0;
}
