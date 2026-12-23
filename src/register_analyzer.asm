; =====================================================================
; register_analyzer.asm - Register and Memory Operations Analyzer
; Assignment 2: registers, addressing modes, flags, bitwise operations
;
; NASM x86-64, built and debugged in SASM (x64 mode).
; The program prints nothing: results are inspected in the debugger.
; [BPn] marks a breakpoint line. The debugger stops BEFORE that line
; runs, so the effect of the previous instruction is visible.
; =====================================================================

default rel                             ; address labels relative to RIP

section .data
    ; 1) Registers
    value_a         dq 100
    value_b         dq 250
    value_c         dq 500
    byte_data       db 0x3A
    word_data       dw 0x1234

    ; 2) Addressing modes: five elements, 8 bytes each
    numbers         dq 10, 20, 30, 40, 50

    ; 4) Bitwise operations
    bit_a           db 0x3C             ; 0011 1100
    bit_b           db 0x0F             ; 0000 1111

section .bss
    ; 1) RAX after each step of the register experiment
    rax_initial     resq 1
    rax_after_al    resq 1
    rax_after_ax    resq 1
    rax_after_eax   resq 1

    ; 2) Values read from the array
    first_direct    resq 1              ; numbers[0], direct
    first_indirect  resq 1              ; numbers[0], register indirect
    third_indexed   resq 1              ; numbers[2], base + index
    fourth_indexed  resq 1              ; numbers[3], base + index
    second_disp     resq 1              ; numbers[1], base + displacement
    third_disp      resq 1              ; numbers[2], base + index + displacement
    fifth_disp      resq 1              ; numbers[4], base + index + displacement

    ; 3) Results and copies of RFLAGS
    zero_result     resq 1
    borrow_result   resw 1
    overflow_result resb 1
    rflags_zero     resq 1
    rflags_borrow   resq 1
    rflags_overflow resq 1

    ; 4) Bitwise results
    and_result      resb 1
    or_result       resb 1
    xor_result      resb 1
    not_result      resb 1

section .text
global main

main:
    push rbp
    mov rbp, rsp                        ; stack frame, also needed by SASM
    push rbx                            ; RBX must be preserved for the caller
    sub rsp, 8                          ; keep the stack 16-byte aligned

; ---------------------------------------------------------------------
; 1) REGISTER OPERATIONS
; ---------------------------------------------------------------------

    ; Task 1: load variables into registers of matching size
    mov rax, [value_a]                  ; RAX = 100 (0x64)
    mov rbx, [value_b]                  ; RBX = 250 (0xFA)
    mov rcx, [value_c]                  ; RCX = 500 (0x1F4)
    xor edx, edx                        ; clear RDX, the DX load keeps old upper bits
    mov al, [byte_data]                 ; [BP1] only the low byte changes: 0x64 -> 0x3A
    mov dx, [word_data]                 ; DX = 0x1234, so DH = 0x12 and DL = 0x34

    ; Task 2: how parts of RAX affect the whole register
    mov rax, 0x123456789ABCDEF0         ; [BP2] Task 1 values are visible here
    mov [rax_initial], rax              ; [BP3] EAX=9ABCDEF0 AX=DEF0 AH=DE AL=F0
    mov al, 0x55                        ; 8-bit write: bits 8-63 are kept
    mov [rax_after_al], rax             ; [BP4] RAX = 0x123456789ABCDE55
    mov ax, 0x1122                      ; 16-bit write: bits 16-63 are kept
    mov [rax_after_ax], rax             ; [BP5] RAX = 0x123456789ABC1122
    mov eax, 0xAABBCCDD                 ; 32-bit write: bits 32-63 become zero
    mov [rax_after_eax], rax            ; [BP6] RAX = 0x00000000AABBCCDD

    ; The same rules for RBX, RCX and RDX, one register size for each
    mov rbx, 0x1111222233334444
    mov rcx, rbx
    mov rdx, rbx
    mov bh, 0xAA                        ; bits 8-15:  RBX = 0x111122223333AA44
    mov cx, 0xBBBB                      ; bits 0-15:  RCX = 0x111122223333BBBB
    mov edx, 0xCCCCCCCC                 ; bits 0-31:  RDX = 0x00000000CCCCCCCC

; ---------------------------------------------------------------------
; 2) ADDRESSING MODES
; ---------------------------------------------------------------------

    ; Part A: register and immediate operands
    mov rax, rbx                        ; [BP7] register:  destination RAX, source RBX
    mov rcx, 100                        ; immediate: destination RCX, source 100
    mov rdx, 0x1234                     ; immediate: destination RDX, source 0x1234

    ; Part B, Task 1: direct, the label itself is the address
    mov rax, [numbers]                  ; [BP8] RAX = 10
    mov [first_direct], rax

    ; Task 2: register indirect, the address is held in RBX
    lea rbx, [numbers]                  ; RBX = address of the array, not its content
    mov rax, [rbx]                      ; RAX = 10
    mov [first_indirect], rax

    ; Task 3: based-indexed, address = base + index * 8
    mov rcx, 2
    mov rax, [rbx + rcx*8]              ; numbers + 16 -> 30
    mov [third_indexed], rax
    inc rcx                             ; next index: 3
    mov rax, [rbx + rcx*8]              ; numbers + 24 -> 40
    mov [fourth_indexed], rax

    ; Task 4: displacement, a constant number of bytes is added
    mov rax, [rbx + 8]                  ; numbers + 8 -> 20
    mov [second_disp], rax
    mov rcx, 1
    mov rax, [rbx + rcx*8 + 8]          ; numbers + 8 + 8 = +16 -> 30
    mov [third_disp], rax
    mov rax, [rbx + rcx*8 + 24]         ; numbers + 8 + 24 = +32 -> 50
    mov [fifth_disp], rax

; ---------------------------------------------------------------------
; 3) PROCESSOR FLAGS
; PUSHFQ copies RFLAGS to the stack, POP moves the copy into memory.
; MOV does not change the flags, so the result can be stored first.
; ---------------------------------------------------------------------

    ; Part A: zero result
    mov rax, 25                         ; [BP9] all array values are stored
    sub rax, 25                         ; RAX = 0
    mov [zero_result], rax              ; [BP10] ZF=1 CF=0 SF=0 OF=0
    pushfq
    pop qword [rflags_zero]

    ; Parts B and C: unsigned borrow and negative sign
    mov ax, 3
    sub ax, 5                           ; AX = 0xFFFE
    mov [borrow_result], ax             ; [BP11] ZF=0 CF=1 SF=1 OF=0
    pushfq
    pop qword [rflags_borrow]

    ; Part D: signed overflow
    mov al, 127                         ; largest signed 8-bit value
    add al, 1                           ; AL = 0x80, which is -128 when signed
    mov [overflow_result], al           ; [BP12] ZF=0 CF=0 SF=1 OF=1
    pushfq
    pop qword [rflags_overflow]

; ---------------------------------------------------------------------
; 4) BITWISE OPERATIONS
; ---------------------------------------------------------------------

    mov al, [bit_a]
    and al, [bit_b]                     ; 1 only where both bits are 1
    mov [and_result], al                ; [BP13] AL = 0x0C

    mov al, [bit_a]
    or al, [bit_b]                      ; 1 where at least one bit is 1
    mov [or_result], al                 ; [BP14] AL = 0x3F

    mov al, [bit_a]
    xor al, [bit_b]                     ; 1 where the bits are different
    mov [xor_result], al                ; [BP15] AL = 0x33

    mov al, [bit_a]
    not al                              ; every bit inverted, flags unchanged
    mov [not_result], al                ; [BP16] AL = 0xC3, flags same as at BP15

    xor eax, eax                        ; [BP17] return code 0
    add rsp, 8
    pop rbx
    pop rbp
    ret
