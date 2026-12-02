#define _POSIX_C_SOURCE 200809L
#include "kru_mp52.h"
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>
/* Read directly to avoid allocations in the measurement harness itself. */
static int count_maps(void){
 int fd=open("/proc/self/maps",O_RDONLY);char buf[8192];int total=0;ssize_t n;
 if(fd<0)return -1;
 while((n=read(fd,buf,sizeof(buf)))>0)
  for(ssize_t i=0;i<n;i++)total+=(buf[i]=='\n');
 close(fd);return n<0?-1:total;
}
static int count_threads(void){
 FILE*f=fopen("/proc/self/status","r");if(!f)return -1;
 char line[256];int count=-1;
 while(fgets(line,sizeof(line),f))if(sscanf(line,"Threads:\t%d",&count)==1)break;
 fclose(f);return count;
}
int main(void){
 size_t n=777,need=kru_mp52_scratch_limbs(n);
 uint64_t*a=calloc(n,8),*b=calloc(n,8),*o=calloc(2*n+1,8),*w=calloc(need+1,8);
 if(!a||!b||!o||!w)return 1;
 for(size_t i=0;i<n;i++){a[i]=i*123456789;b[i]=i*3123123;}
 w[need]=0xbadc0ffee0ddf00dull;
 for(int i=0;i<50;i++)if(kru_mp52_mul(a,b,o,n,w,need))return 2;
 int before=count_maps(),threads=count_threads();
 for(int i=0;i<2000;i++){
  if(kru_mp52_mul(a,b,o,n,w,need))return 3;
  if(w[need]!=0xbadc0ffee0ddf00dull)return 4;
  if(kru_mp52_mul(a,b,o,n,w,need-1)!=-4)return 5;
 }
 int after=count_maps(),thread_after=count_threads();
 if(before!=after||threads!=thread_after){fprintf(stderr,"mapping/thread growth %d->%d, %d->%d\n",before,after,threads,thread_after);return 6;}
 printf("R52 2000-call resource PASS: maps %d -> %d threads %d -> %d\n",before,after,threads,thread_after);
 free(a);free(b);free(o);free(w);return 0;
}
