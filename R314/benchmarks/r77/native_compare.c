#define _GNU_SOURCE
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/mman.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>
#include <time.h>
#include <inttypes.h>
typedef uint64_t (*fn_t)(uint64_t);
static uint64_t sink;
__attribute__((noinline)) uint64_t c_reference(uint64_t n) {
 uint64_t sum=0;
 for(uint64_t i=0;i<n;i++)sum+=i;
 return sum;
}
fn_t load(char *name){
 int fd=open(name,O_RDONLY);if(fd<0){perror(name);exit(1);}
 struct stat st;if(fstat(fd,&st))exit(1);
 size_t len=st.st_size;
 uint8_t *b=mmap(0,len,PROT_READ|PROT_WRITE|PROT_EXEC,MAP_PRIVATE,fd,0);
 if(b==MAP_FAILED)exit(1);
 close(fd);
 int32_t rel;memcpy(&rel,b+0x205,4);
 return (fn_t)(b+0x209+rel);
}
static uint64_t now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000ull+t.tv_nsec;}
static double run(fn_t f,int count,int size){
 uint64_t total=0;
 uint64_t start=now();
 for(int i=0;i<count;i++) {
  uint64_t n=(uint64_t)size + ((i*7)&31);
  total^=f(n);
 }
 uint64_t end=now(); sink=total;
 return (end-start)*1e-6;
}
int main(int argc,char**argv){
 if(argc!=5) return 2;
 fn_t a=load(argv[1]),b=load(argv[2]);
 fn_t funcs[]={a,b,c_reference};
 int count=atoi(argv[3]),size=atoi(argv[4]);
 for(int i=0;i<3;i++){
  if(funcs[i](100)!=4950)exit(4);
 }
 for(int r=0;r<13;r++){
  int order[]={r%3,(r+1)%3,(r+2)%3};
  for(int j=0;j<3;j++){
   int k=order[j];
   printf("%d,%d,%.6f\n",r,k,run(funcs[k],count,size));
  }
 }
 return 0;
}
