#include "kru_numeric44.h"
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
int main(void) {
    double a[16], b[16], out[16];
    for (unsigned i=0;i<16;i++) {a[i]=i+1;b[i]=i-2;out[i]=-1;}
    KruF64View2 dst={out,16,4,4,4,1};
    KruF64View2 va={a,16,4,4,4,1};
    KruF64View2 vb={b,16,4,4,4,1};
    if(kru_f64_add_broadcast2_mt(&dst,&va,&vb,0))return 1;
    for(unsigned i=0;i<16;i++)if(out[i]!=a[i]+b[i])return 2;
    if(kru_f64_mul_broadcast2_mt(&dst,&va,&vb,0))return 3;
    for(unsigned i=0;i<16;i++)if(out[i]!=a[i]*b[i])return 4;
    /* no stores on rejection, including pointers that are inside other spans */
    KruF64View2 partial=dst;
    partial.data=a+1; partial.capacity=15;
    double saved[16]; memcpy(saved,a,sizeof a);
    if(kru_f64_add_broadcast2_mt(&partial,&va,&vb,0)!=-2)return 5;
    if(memcmp(saved,a,sizeof a))return 6;
    if(kru_f64_add_mt(out,a,b,16,0))return 7;
    if(kru_f64_mul_mt(out,a,b,16,0))return 8;
    if(kru_f64_mul_mt(a+1,a,b,15,0)!=-1)return 9;
    double scalar=0;
    if(kru_f64_dot_mt(&scalar,a,b,16,0))return 10;
    if(!isfinite(scalar))return 11;
    puts("R44_C_ABI_PASS");return 0;
}
