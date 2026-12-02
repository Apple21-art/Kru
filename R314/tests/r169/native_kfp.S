/* Freestanding fixture for the Kru native ELF linker. */
.intel_syntax noprefix
.text
.globl _start
_start:
    sub rsp,48
    mov dword ptr [rsp+32],0x3f800000
    mov dword ptr [rsp+36],0x80000000
    lea rdi,[rsp+32]
    mov esi,2
    lea rdx,[rsp+16]
    mov ecx,2
    lea r8,[rsp+24]
    mov r9d,1
    mov qword ptr [rsp],0
    call kru_kfp_quantize
    test eax,eax
    jne fail
    cmp word ptr [rsp+16],0x8078
    jne fail
    cmp byte ptr [rsp+24],119
    jne fail
    xor edi,edi
    jmp exit
fail:
    mov edi,1
exit:
    mov eax,60
    syscall
.section .note.GNU-stack,"",@progbits
