/* Development ABI smoke. GCC/Clang used only as independent C reference. */
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <math.h>
#include "../../include/kru_numeric41.h"
_Static_assert(sizeof(KruF64View2)==48, "incorrect view ABI size");
int main(void) {
    double a[4]={1,2,3,4}, b[4]={5,6,7,8}, out[4]={0};
    kru_f64_add(out,a,b,4);
    for (size_t i=0;i<4;i++) if(out[i]!=(double)(6+2*i))return 1;
    if(kru_f64_dot(a,b,4)!=70.0)return 2;
    if(kru_f64_sum(a,4)!=10.0)return 3;
    KruF64View2 d={out,4,2,2,2,1};
    KruF64View2 lhs={a,4,2,2,2,1};
    KruF64View2 rhs={b,4,1,2,2,1};
    if(kru_f64_add_broadcast2(&d,&lhs,&rhs))return 4;
    if(out[0]!=6||out[1]!=8||out[2]!=8||out[3]!=10)return 5;
    void *buf=kru_buffer_alloc(65536);
    if(!buf)return 6;
    ((uint32_t*)buf)[123]=0xDEADBEEFu;
    if(((uint32_t*)buf)[123]!=0xDEADBEEFu)return 7;
    if(kru_buffer_release(buf,65536)!=0)return 8;
    puts("R41_C_ABI_PASS");
    return 0;
}
