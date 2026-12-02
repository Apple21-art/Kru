#include <stdint.h>
static uint64_t work(uint64_t a,uint64_t b,uint64_t n) {
  uint64_t sum=0;
  uint64_t i=0;
  while(i<n) {
    const uint64_t p=a*b;
    sum+=p;
    i+=1;
  }
  return sum;
}
uint64_t kru_matched(uint64_t n){return work(7,9,n);}
