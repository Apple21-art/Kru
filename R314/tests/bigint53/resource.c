#define _POSIX_C_SOURCE 200809L
#include "kru_bigint53.h"
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
static size_t count_maps(void){FILE*f=fopen("/proc/self/maps","r");if(!f)return 0;char buf[4096];size_t n=0;while(fgets(buf,sizeof(buf),f))n++;fclose(f);return n;}
static size_t count_tasks(void){DIR*d=opendir("/proc/self/task");if(!d)return 0;size_t n=0;struct dirent*e;while((e=readdir(d)))if(e->d_name[0]!='.')n++;closedir(d);return n;}
int main(void){
 const size_t n=128;
 uint64_t a[128]={0},b[128]={0},q[128],r[128],s[257],o[129],p[128],mul[256];
 a[0]=3;a[70]=1;b[0]=7;b[64]=1;
 size_t sn=kru_mp52_scratch_limbs(n);
 uint64_t*ms=calloc(sn?sn:1,sizeof(uint64_t));if(!ms)return 1;
 char decimal[3000];size_t written=0;int sig=0,qs=0,rs=0,os=0;
 if(kru_big53_udivrem(a,n,b,n,q,n,r,n,s,257)!=0)return 2;
 if(kru_big53_format(a,n,1,decimal,sizeof(decimal),&written,p,n)!=0)return 3;
 size_t maps0=count_maps(),tasks0=count_tasks();
 for(int i=0;i<2000;i++){
  if(kru_big53_udivrem(a,n,b,n,q,n,r,n,s,257)!=0)return 4;
  if(kru_big53_sdivrem(a,n,1,b,n,-1,q,n,&qs,r,n,&rs,s,257)!=0)return 5;
  if(kru_big53_add(a,n,1,b,n,-1,o,n+1,&os)!=0)return 6;
  if(kru_big53_mul(a,n,1,b,n,-1,mul,2*n,&os,ms,sn)!=0)return 7;
  if(kru_big53_parse(decimal,written,o,n+1,&sig,s,257)!=0)return 8;
  if(sig!=1 || o[0]!=a[0] || o[70]!=1)return 9;
 }
 size_t maps1=count_maps(),tasks1=count_tasks();
 if(tasks0!=tasks1 ||
#ifndef KRU_SANITIZER_TEST
    maps0!=maps1
#else
    0
#endif
   ){fprintf(stderr,"maps %zu -> %zu, tasks %zu -> %zu\n",maps0,maps1,tasks0,tasks1);return 10;}
 printf("R53 resource PASS: 2000 loops maps=%zu tasks=%zu\n",maps1,tasks1);
 free(ms);return 0;
}
