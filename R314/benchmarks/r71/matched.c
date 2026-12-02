#include <stdint.h>
__attribute__((noinline)) uint64_t work_independent(uint64_t a,uint64_t b,uint64_t c,uint64_t n) {
    uint64_t sum=0;
    for(uint64_t i=0;i<n;i++){
        uint64_t p=a*b;
        uint64_t q=b+c;
        uint64_t r=c-a;
        sum+=p;
        sum+=q;
        sum+=r;
    }
    return sum;
}
__attribute__((noinline)) uint64_t work_dependent(uint64_t a,uint64_t b,uint64_t c,uint64_t n) {
    uint64_t sum=0;
    for(uint64_t i=0;i<n;i++){
        uint64_t p=a*b;
        uint64_t q=p+c;
        uint64_t r=q-b;
        sum+=p;
        sum+=q;
        sum+=r;
    }
    return sum;
}
__attribute__((noinline)) uint64_t work_dynamic(uint64_t a,uint64_t b,uint64_t c,uint64_t n) {
    uint64_t sum=0;
    for(uint64_t i=0;i<n;i++){
        uint64_t p=a*b;
        uint64_t q=p+i;
        uint64_t r=q-b;
        sum+=p;
        sum+=q;
        sum+=r;
    }
    return sum;
}
uint64_t entry_independent(uint64_t n){return work_independent(7,9,11,n);}
uint64_t entry_dependent(uint64_t n){return work_dependent(7,9,11,n);}
uint64_t entry_dynamic(uint64_t n){return work_dynamic(7,9,11,n);}
