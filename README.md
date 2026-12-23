# Assignment 2: Register and Memory Operations Analyzer

## A. Project Overview

This project is about learning how to work with registers, memory, flags and bits, and how to move data in a 64-bit program. The results are checked in the SASM debugger.

| Part | What the program does |
|---|---|
| Registers | Loads variables of different sizes, then changes AL, AX and EAX and saves RAX after each change |
| Addressing | Reads an array with register, immediate, direct, indirect, indexed and displacement addressing |
| Flags | Produces a zero, a borrow and a signed overflow, and saves RFLAGS each time |
| Bitwise | Applies AND, OR, XOR and NOT to one-byte values and stores the results |

A breakpoint stops the program *before* the marked line runs, so it shows the effect of the instruction above it.

## B. Register Organization

### General-purpose registers

EAX, AX and AL are not separate registers, because they are all parts of one register called RAX. RAX has 64 bits of space. EAX is a place in the same register, but it is 32 bits long and takes the lower end of RAX. AX is a part of both RAX and EAX and holds the last 16 bits. AL is a part of all of them and takes the last 8 bits.

| 64 bits | 32 bits (0-31) | 16 bits (0-15) | 8 bits (8-15) | 8 bits (0-7) |
|---|---|---|---|---|
| RAX | EAX | AX | AH | AL |
| RBX | EBX | BX | BH | BL |
| RCX | ECX | CX | CH | CL |
| RDX | EDX | DX | DH | DL |

### Task 1: loading values of different sizes

RAX had 100 (`0x64`) in it. After I moved `byte_data` into AL, the last byte `0x64` simply became `0x3A`, because AL is the last 8 bits of RAX.

![Values before the AL load](docs/screenshots/01_task1_before.png)
![Values after Task 1](docs/screenshots/02_task1_after.png)

### Task 2: changing part of a register

| Step | Instruction | RAX afterwards | What changed |
|---|---|---|---|
| 1 | `mov rax, 0x123456789ABCDEF0` | `0x123456789ABCDEF0` | all 64 bits |
| 2 | `mov al, 0x55` | `0x123456789ABCDE55` | bits 0-7 |
| 3 | `mov ax, 0x1122` | `0x123456789ABC1122` | bits 0-15 |
| 4 | `mov eax, 0xAABBCCDD` | `0x00000000AABBCCDD` | bits 0-31 written, bits 32-63 cleared |

After step 1 the parts are EAX = `0x9ABCDEF0`, AX = `0xDEF0`, AH = `0xDE` and AL = `0xF0`.

![RAX after the 64-bit load](docs/screenshots/03_rax_initial.png)
![RAX after writing AL](docs/screenshots/04_rax_after_al.png)
![RAX after writing AX](docs/screenshots/05_rax_after_ax.png)
![RAX after writing EAX](docs/screenshots/06_rax_after_eax.png)

When we write to EAX, the upper 32 bits of RAX become zeros. This makes the work easier for the processor: it does not have to wait for the old value of RAX and join it with the new one. Writing to AX or AL is different, the other bits stay the same.

The other registers follow the same rules. All three start as `0x1111222233334444`:

| Instruction | Result |
|---|---|
| `mov bh, 0xAA` | RBX = `0x111122223333AA44` |
| `mov cx, 0xBBBB` | RCX = `0x111122223333BBBB` |
| `mov edx, 0xCCCCCCCC` | RDX = `0x00000000CCCCCCCC` |

![RBX, RCX and RDX after partial writes](docs/screenshots/07_other_registers.png)

### Special-purpose registers

| Register | Role |
|---|---|
| RIP | Holds the address of the next instruction. It changes by itself and through jumps, calls and returns; `mov` cannot write to it. |
| RFLAGS | Holds status bits such as ZF, CF, SF and OF, plus control bits. |
| RSP | Points to the top of the stack. `push` and `call` decrease it, `pop` and `ret` increase it. |
| RBP | Usually marks a fixed point in the current stack frame. |
| CS | Selects the code segment and helps determine the privilege level and the 64-bit mode. |
| DS | Data segment. Its base is treated as 0 in 64-bit mode. |
| SS | Stack segment. Its base is also treated as 0. |
| ES | Extra segment, used by string instructions in older modes. Its base is treated as 0. |

>  **[5]** Какие регистры для вычислений, а какие особые? Как меняется RIP после команды? (mov al: 6 байт, mov dx: 7, mov rax с большой константой: 10)

![RIP, RSP and RFLAGS before one step](docs/screenshots/08_rip_before.png)
![RIP, RSP and RFLAGS after one step](docs/screenshots/09_rip_after.png)

## C. Addressing Modes

### Register and immediate operands

| Instruction | Destination | Source | Mode |
|---|---|---|---|
| `mov rax, rbx` | RAX | RBX | register |
| `mov rcx, 100` | RCX | constant 100 | immediate |
| `mov rdx, 0x1234` | RDX | constant `0x1234` | immediate |

>  **[6]** Чем регистровый операнд отличается от константы?

![Register and immediate addressing](docs/screenshots/10_register_immediate.png)

### Memory operands

The array is `numbers dq 10, 20, 30, 40, 50`. The general formula for an address is:

```
effective address = base + index * scale + displacement
```

- **Base** is a register with a starting address. Here it is RBX, loaded by `lea rbx, [numbers]`.
- **Index** is a register with an element number. Here it is RCX.
- **Scale** is 1, 2, 4 or 8. It is 8 here because each `dq` element takes 8 bytes.
- **Displacement** is a constant number of bytes.

| Mode | Operand | Offset from `numbers` | Value | Stored in |
|---|---|---|---|---|
| Direct | `[numbers]` | 0 | 10 | `first_direct` |
| Register indirect | `[rbx]` | 0 | 10 | `first_indirect` |
| Based-indexed, RCX = 2 | `[rbx + rcx*8]` | 2 * 8 = 16 | 30 | `third_indexed` |
| Based-indexed, RCX = 3 | `[rbx + rcx*8]` | 3 * 8 = 24 | 40 | `fourth_indexed` |
| Displacement | `[rbx + 8]` | 8 | 20 | `second_disp` |
| Index and displacement, RCX = 1 | `[rbx + rcx*8 + 8]` | 8 + 8 = 16 | 30 | `third_disp` |
| Index and displacement, RCX = 1 | `[rbx + rcx*8 + 24]` | 8 + 24 = 32 | 50 | `fifth_disp` |

>  **[7]** Чем lea отличается от mov? Почему индекс умножаем на 8?

![Array and stored values in memory](docs/screenshots/11_memory_addressing.png)

## D. Processor Flags

- **ZF** is 1 when the result is zero.
- **CF** is 1 when an unsigned operation needs a carry out of, or a borrow into, the highest bit.
- **SF** is a copy of the highest bit of the result.
- **OF** is 1 when the result does not fit in the signed range.

| Operation | Result | ZF | CF | SF | OF | Saved RFLAGS |
|---|---|---|---|---|---|---|
| 25 - 25 | 0 | 1 | 0 | 0 | 0 | `0x246` |
| 3 - 5 (16-bit) | `0xFFFE` | 0 | 1 | 1 | 0 | `0x293` |
| 127 + 1 (8-bit) | `0x80` | 0 | 0 | 1 | 1 | `0xA92` |

The assignment mentions four experiments: the carry and sign experiments share the same subtraction, which gives three rows. In RFLAGS, CF is bit 0, ZF is bit 6, SF is bit 7 and OF is bit 11. The saved values also contain flags that are not studied here, such as PF, AF and IF.

>  **[8]** Почему после 25 - 25 загорелся ZF?

![Flags after 25 - 25](docs/screenshots/12_flags_zero.png)

>  **[9]** Почему после 3 - 5 горят CF и SF, а OF нет? (0xFFFE = 65534 без знака = -2 со знаком)

![Flags after 3 - 5](docs/screenshots/13_flags_borrow.png)

>  **[10]** Почему после 127 + 1 горит OF, а CF нет?

![Flags after 127 + 1](docs/screenshots/14_flags_overflow.png)

>  **[11]** Главная разница между CF и OF своими словами. Почему три опыта дали разные флаги?

`mov` does not change the flags, so the program can store the result first and then save RFLAGS with `pushfq` and `pop`.

## E. Bitwise Operations

| Operation | Operand A | Operand B | Result |
|---|---|---|---|
| AND | `0x3C` = `0011 1100` | `0x0F` = `0000 1111` | `0x0C` = `0000 1100` |
| OR | `0x3C` = `0011 1100` | `0x0F` = `0000 1111` | `0x3F` = `0011 1111` |
| XOR | `0x3C` = `0011 1100` | `0x0F` = `0000 1111` | `0x33` = `0011 0011` |
| NOT | `0x3C` = `0011 1100` | - | `0xC3` = `1100 0011` |

Bits are numbered from 0 on the right.

>  **[12]** Что делает каждая операция AND, OR, XOR, NOT и где пригодится? Почему NOT не меняет флаги и как это видно в программе?

![AND result](docs/screenshots/15_and.png)
![OR result](docs/screenshots/16_or.png)
![XOR result](docs/screenshots/17_xor.png)
![NOT result](docs/screenshots/18_not.png)
![All results in memory](docs/screenshots/19_results_memory.png)

## F. Instructions to Compile and Run

**Source file:** `src/register_analyzer.asm`

**Environment:** SASM on 64-bit Windows or Linux, with NASM as the assembler and x64 mode. On Linux, `nasm`, `gcc` and `gdb` must be installed.

1. Start SASM. In the settings, on the build tab, choose **NASM** and **x64**. Keep the default build options.
2. Open `src/register_analyzer.asm`.
3. Build and run the program. It finishes without printing anything, which is expected.
4. Set breakpoints on the lines marked `[BP...]` and start debugging.
5. Turn on the registers and memory windows in the Debug menu. In the memory window, enter a variable name such as `numbers` or `and_result` and choose its size.
6. Continue from one breakpoint to the next. SASM shows RFLAGS as `eflags` and lists the flags that are set.

Command line alternative on Linux:

```
nasm -f elf64 src/register_analyzer.asm -o register_analyzer.o
gcc -no-pie register_analyzer.o -o register_analyzer
./register_analyzer
echo $?
```

The last command prints `0`. The linker may warn about a missing `.note.GNU-stack` section; this does not affect the program.

## G. Reflection

>  **[13]** 1-2 абзаца: что нового узнали о регистрах, как адресация даёт доступ к памяти, зачем нужны флаги, где применяют битовые операции, что было трудно именно вам.
