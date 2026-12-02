#define _GNU_SOURCE
#include <stdint.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <dlfcn.h>
#include <time.h>
typedef uint64_t U;typedef int(*Fn)(U*,const U*,size_t,U);
static uint64_t ns(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000+t.tv_nsec;}
int main(int argc,char**argv){if(argc!=3)return 2;U v[32],init[33],u[33],ref[33];
 for(int i=0;i<32;i++)v[i]=UINT64_MAX-i;for(int i=0;i<33;i++)init[i]=0xfedcba9876543210ULL+i;
 puts("sample,implementation,first_ns,warm_total_ns,warm_calls");
 for(int s=0;s<25;s++)for(int k=0;k<2;k++){int j=(k+s)%2;void*h=dlopen(argv[1+j],RTLD_NOW|RTLD_LOCAL);if(!h)return 3;Fn f=(Fn)dlsym(h,"observe157cold");if(!f)return 4;
 memcpy(u,init,sizeof(u));uint64_t t=ns();f(u,v,32,UINT64_MAX);uint64_t first=ns()-t;
 t=ns();for(int n=0;n<64;n++)f(u,v,32,UINT64_MAX);uint64_t warm=ns()-t;
 if(s==0&&k==0)memcpy(ref,u,sizeof(u));if(memcmp(ref,u,sizeof(u)))return 5;
 printf("%d,%d,%llu,%llu,64\n",s,j,(unsigned long long)first,(unsigned long long)warm);if(dlclose(h))return 6;}
 return 0;}
