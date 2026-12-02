/* Development-only paired benchmark adapter, not a Kru production dependency.
 * Build: gcc -O2 -std=c11 -D_POSIX_C_SOURCE=200809L -o /tmp/bench170
 *        tests/r170/bench_modword170.c runtime/modword170/modword170.o
 * Matching boundary: checked (a*b)%mod API; result pointer written on success.
 * No use of GMP or C code inside the shipped assembly runtime.
 */
#include <stdint.h>
#include <stdio.h>
#include <time.h>
#include <inttypes.h>
#define N 4096
#define R 400
#define TRIALS 9
extern int kru_u64_mulmod170(uint64_t,uint64_t,uint64_t,uint64_t*);
static uint64_t a[N],b[N],m[N];
static volatile uint64_t global_sink;
static uint64_t rng=0x17033a0a5555bbccull;
static uint64_t rand64(void){uint64_t z=rng;z^=z>>12;z^=z<<25;z^=z>>27;rng=z;return z*2685821657736338717ull;}
__attribute__((noinline)) static int wide_peer(uint64_t x,uint64_t y,uint64_t mod,uint64_t *out){
    if (!mod || !out) return -22;
    if ((uintptr_t)out>UINTPTR_MAX-sizeof(*out)) return -22;
    *out=(uint64_t)(((__uint128_t)x*y)%mod);
    return 0;
}
static double now_ns(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return t.tv_sec*1e9+t.tv_nsec;}
__attribute__((noinline)) static double bench(int (*fn)(uint64_t,uint64_t,uint64_t,uint64_t*),int rep){
    uint64_t result=0,checksum=0;
    double start=now_ns();
    for(int r=0;r<rep;r++){
        for(int i=0;i<N;i++){
            if(fn(a[i],b[i],m[i],&result)) return -1;
            checksum^=result+((uint64_t)i<<1);
        }
    }
    double elapsed=now_ns()-start;
    global_sink=checksum;
    return elapsed/(N*rep);
}
static int profile(const char *name,int mode){
    for(int i=0;i<N;i++){
        a[i]=rand64();b[i]=rand64();
        if(mode==0) m[i]=rand64()|0x8000000000000001ull;
        else if(mode==1) m[i]=(rand64()|0x8000000000000000ull)&~1ull;
        else if(mode==2) m[i]=(rand64()&0xffffull)|3ull;
        else m[i]=1;
        uint64_t l=0,w=0;
        if(kru_u64_mulmod170(a[i],b[i],m[i],&l)||wide_peer(a[i],b[i],m[i],&w)||l!=w){
            fprintf(stderr,"semantic mismatch at %d\n",i);return 1;
        }
    }
    bench(wide_peer,5);bench(kru_u64_mulmod170,5);
    for(int t=0;t<TRIALS;t++){
        int flip=t&1;
        double x=bench(flip?kru_u64_mulmod170:wide_peer,R);
        double y=bench(flip?wide_peer:kru_u64_mulmod170,R);
        printf("%s,%d,%s,%.3f,%.3f,%d,paired\n",name,t,flip?"kru":"c_u128",x,y,N*R);
    }
    printf("%s,AA,c_u128,%.3f,%.3f,%d,same_code\n",name,bench(wide_peer,R),bench(wide_peer,R),N*R);
    return 0;
}
int main(void){
    printf("profile,trial,first,ns_a,ns_b,selected_ops,protocol\n");
    if(profile("full_odd",0)||profile("full_even",1)||profile("small_odd",2)||profile("modulus_one",3))return 1;
    return 0;
}
