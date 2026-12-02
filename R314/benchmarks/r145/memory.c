#define _POSIX_C_SOURCE 200809L
/* Development observer only; malloc/libc/dlopen are not Kru dependencies.
 * Prefault every declared buffer byte, run once, write complete output for
 * independent Python checking, and record this isolated process's max RSS. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dlfcn.h>
#include <sys/resource.h>
typedef size_t(*Query)(size_t);
typedef int(*Mul)(const uint64_t*,const uint64_t*,uint64_t*,size_t,uint64_t*,size_t);
static uint64_t state;
static uint64_t next(void){state^=state<<13;state^=state>>7;state^=state<<17;return state;}
int main(int argc,char**argv){
 if(argc!=5)return 2;
 size_t n=strtoull(argv[2],0,10);state=strtoull(argv[3],0,10);
 if(!n||n>SIZE_MAX/32)return 3;
 void*h=dlopen(argv[1],RTLD_NOW|RTLD_LOCAL);if(!h)return 4;
 Query q=(Query)dlsym(h,"kru_mp52_scratch_limbs");Mul mul=(Mul)dlsym(h,"kru_mp52_mul");
 if(!q||!mul)return 5;
 size_t sc=q(n);if(!sc||sc>SIZE_MAX/8)return 6;
 uint64_t*a=malloc(n*8),*b=malloc(n*8),*o=malloc(n*16),*s=malloc(sc*8);
 if(!a||!b||!o||!s)return 7;
 for(size_t i=0;i<n;i++){a[i]=next();b[i]=next();}
 a[n-1]|=UINT64_C(1)<<63;b[n-1]|=UINT64_C(1)<<63;
 memset(o,0xa5,n*16);memset(s,0xa5,sc*8);
 if(mul(a,b,o,n,s,sc))return 8;
 struct rusage usage;if(getrusage(RUSAGE_SELF,&usage))return 9;
 /* VmHWM belongs to this post-exec address space. ru_maxrss is also retained
  * because some process launch paths can preserve a larger pre-exec maximum. */
 unsigned long long hwm=0;char line[256];FILE*status=fopen("/proc/self/status","r");
 if(!status)return 11;
 while(fgets(line,sizeof(line),status))if(sscanf(line,"VmHWM: %llu kB",&hwm)==1)break;
 fclose(status);if(!hwm)return 12;
 unsigned long long rss=0;FILE*rollup=fopen("/proc/self/smaps_rollup","r");
 if(!rollup)return 13;
 while(fgets(line,sizeof(line),rollup))if(sscanf(line,"Rss: %llu kB",&rss)==1)break;
 fclose(rollup);if(!rss)return 14;
 FILE*f=fopen(argv[4],"wb");if(!f||fwrite(o,8,2*n,f)!=2*n||fclose(f))return 10;
 printf("{\"n\":%zu,\"scratch_bytes\":%zu,\"declared_buffer_bytes\":%zu,\"live_rss_bytes\":%llu,\"peak_rss_bytes\":%llu,\"rusage_maxrss_bytes\":%llu,\"prefaulted\":true}\n",
        n,sc*8,n*32+sc*8,rss*1024,hwm*1024,(unsigned long long)usage.ru_maxrss*1024);
 free(a);free(b);free(o);free(s);dlclose(h);return 0;
}
