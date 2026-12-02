/* Native linker smoke: X25519 public key and empty detached AEAD. */
.intel_syntax noprefix
.text
.globl _start
_start:
    sub rsp,96
    lea rdi,[rsp+64]
    mov esi,32
    lea rdx,[rip+scalar]
    call kru_cryptox169_x25519_public
    test eax,eax
    jne fail
    lea rsi,[rsp+64]
    lea rdi,[rip+public_key]
    mov ecx,32
    repe cmpsb
    jne fail
    xor edi,edi
    xor esi,esi
    lea rdx,[rsp+48]
    xor ecx,ecx
    xor r8d,r8d
    xor r9d,r9d
    mov qword ptr [rsp],0
    lea rax,[rip+zero_key]
    mov qword ptr [rsp+8],rax
    mov qword ptr [rsp+16],rax
    call kru_aead169_seal
    test eax,eax
    jne fail
    lea rsi,[rsp+48]
    lea rdi,[rip+tag]
    mov ecx,16
    repe cmpsb
    jne fail
    xor edi,edi
    jmp exit
fail:
    mov edi,1
exit:
    mov eax,60
    syscall
.section .rodata
scalar: .byte 119,7,109,10,115,24,165,125,60,22,193,114,81,178,102,69,223,76,47,135,235,192,153,42,177,119,251,165,29,185,44,42
public_key: .byte 133,32,240,9,137,48,167,84,116,139,125,220,180,62,247,90,13,191,58,13,38,56,26,244,235,164,169,142,170,155,78,106
tag: .byte 78,185,114,201,168,251,58,27,56,43,180,211,111,95,250,209
zero_key: .zero 32
.section .note.GNU-stack,"",@progbits
