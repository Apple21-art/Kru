#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include "kru_lowp49.h"
int main(void) {
 float v[] = {1.0f, -2.0f, 3.0f, 0.0f, -0.0f};
 uint16_t h[5] = {0};
 uint16_t b[5] = {0};
 uint8_t e4[5] = {0},e5[5] = {0};
 float out[5] = {0};
 if (kru_lp49_f32_to_f16(v,h,5) || h[0] != 0x3c00 || h[1] != 0xc000 || h[4]!=0x8000) return 1;
 if (kru_lp49_f16_to_f32(h,out,5) || memcmp(v,out,sizeof(v))) return 2;
 if (kru_lp49_f32_to_bf16(v,b,5) || b[0]!=0x3f80 || b[1]!=0xc000 || b[4]!=0x8000) return 3;
 if (kru_lp49_bf16_to_f32(b,out,5) || memcmp(v,out,sizeof(v))) return 4;
 if (kru_lp49_f32_to_e4m3fn(v,e4,5) || e4[0]!=0x38 || e4[1]!=0xc0 || e4[4]!=0x80) return 5;
 if (kru_lp49_e4m3fn_to_f32(e4,out,5) || memcmp(v,out,sizeof(v))) return 6;
 if (kru_lp49_f32_to_e5m2(v,e5,5) || e5[0]!=0x3c || e5[1]!=0xc0 || e5[4]!=0x80) return 7;
 if (kru_lp49_e5m2_to_f32(e5,out,5) || memcmp(v,out,sizeof(v))) return 8;
 int8_t src[] = {-8,-7,-1,0,7};
 int8_t signed_out[5] = {0};
 uint8_t packed[3] = {0};
 if (kru_lp49_pack_i4(src,packed,5) || packed[0]!=0x98 || packed[1]!=0x0f || packed[2]!=0x07) return 9;
 if (kru_lp49_unpack_i4(packed,signed_out,5) || memcmp(src,signed_out,5)) return 10;
 packed[0]=0xa5;
 if (kru_lp49_f32_to_f16((const float*)packed,(uint16_t*)packed,1)!=-2 || packed[0]!=0xa5) return 11;
 return 0;
}
