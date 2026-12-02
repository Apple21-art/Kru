/* Offline-only x86-64 codegen comparison; NOT linked into Kru.
   Independent processor-specific wall-clock evidence from native ELF functions.
   Run pairs in alternating order to reduce frequency/drift bias. */
#define _GNU_SOURCE
#include <errno.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

typedef uint64_t (*fn1)(uint64_t);
static volatile uint64_t sink;
static fn1 elf_fn(const char *name,void **mapping,size_t *sz){
 FILE *f=fopen(name,"rb");if(!f){perror(name);exit(1);}
 struct stat st;if(fstat(fileno(f),&st)||st.st_size<0x250){perror("stat");exit(1);}
 *sz=(size_t)st.st_size;
 *mapping=mmap(NULL,*sz,PROT_READ|PROT_WRITE|PROT_EXEC,MAP_PRIVATE|MAP_ANONYMOUS,-1,0);
 if(*mapping==MAP_FAILED){perror("mmap");exit(1);}
 if(fread(*mapping,1,*sz,f)!=*sz){perror("read");exit(1);}fclose(f);
 unsigned char *b=(unsigned char*)*mapping;
 if(memcmp(b,"\177ELF",4)||b[0x204]!=0xe8){fprintf(stderr,"unsupported ELF layout\n");exit(1);}
 int32_t rel;memcpy(&rel,b+0x205,4);
 int64_t pos=0x209+(int64_t)rel+8;
 if(pos<0x200||(uint64_t)pos>=*sz){fprintf(stderr,"bad function offset\n");exit(1);}
 return (fn1)(void*)(b+pos);
}
static double measure(fn1 f,uint64_t *check,int runs){
 struct timespec a,b;
 uint64_t x=0x123456789abcdef1ull;
 for(int i=0;i<10000;i++) x=f(x+0x9e3779b97f4a7c15ull);
 x=0x123456789abcdef1ull;
 clock_gettime(CLOCK_MONOTONIC_RAW,&a);
 for(int i=0;i<runs;i++)x=f(x+0x9e3779b97f4a7c15ull);
 clock_gettime(CLOCK_MONOTONIC_RAW,&b);
 *check=x;sink^=x;
 return ((b.tv_sec-a.tv_sec)*1000000000.0+(b.tv_nsec-a.tv_nsec))/(double)runs;
}
int main(int argc,char **argv){
 if(argc!=4){fprintf(stderr,"usage: measure old.elf new.elf ITERATIONS\n");return 2;}
 int it=atoi(argv[3]);if(it<10000||it>100000000){fprintf(stderr,"bad iterations\n");return 2;}
 void *oldm,*newm;size_t os,ns;
 fn1 old=elf_fn(argv[1],&oldm,&os),new=elf_fn(argv[2],&newm,&ns);
 for(int round=0;round<9;round++){
  uint64_t oldcheck=0,newcheck=0;double a,b;
  if(round&1){b=measure(new,&newcheck,it);a=measure(old,&oldcheck,it);}
  else {a=measure(old,&oldcheck,it);b=measure(new,&newcheck,it);}
  if(oldcheck!=newcheck){fprintf(stderr,"wrong checksum: %" PRIu64 " vs %" PRIu64 "\n",oldcheck,newcheck);return 1;}
  printf("%d,%.6f,%.6f,%" PRIu64 "\n",round,a,b,oldcheck);
 }
 munmap(oldm,os);munmap(newm,ns);
 return 0;
}
