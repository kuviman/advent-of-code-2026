DEFAULT ABS

global _start

%macro syscall 1
    mov rax, %1
    syscall
%endmacro
%macro syscall 2
    mov rax, %1
    mov rdi, %2
    syscall
%endmacro
%macro syscall 3
    mov rax, %1
    mov rdi, %2
    mov rsi, %3
    syscall
%endmacro
%macro syscall 4
    mov rax, %1
    mov rdi, %2
    mov rsi, %3
    mov rdx, %4
    syscall
%endmacro

; unsigned int fd
; char *buf
; size_t count
%macro syscall_read 3
    syscall 0, %1, %2, %3
%endmacro

; unsigned int fd
; const char *buf
; size_t count
%macro syscall_write 3
    syscall 1, %1, %2, %3
%endmacro

; const char *filename
; int flags
; umode_t mode
%macro syscall_open 3
    syscall 2, %1, %2, %3
%endmacro

; unsigned int fd
%macro syscall_close 1
    syscall 3, %1
%endmacro

; unsigned int fd
; off_t offset
; unsigned int whence
%macro syscall_lseek 3
    syscall 8, %1, %2, %3
%endmacro

; int error_code
%macro syscall_exit 1
    syscall 0x3c, %1
%endmacro

; unsigned long brk
%macro syscall_brk 1
    syscall 0xc, %1
%endmacro

SEEK_END equ 2
SEEK_SET equ 0

section .text

; args:
; - rdi :: cstr
; modifies: rbx, al, rdi, rcx
; returns:
; - rdx -- length
strlen:
    mov al, 0
    jmp strfind

; args:
; - rdi :: start of array
; - al -- byte to find (must be present)
; modifies: rbx, rdi, rcx
; returns:
; - rdx -- index of found byte
strfind:
    mov rbx, rdi
    sub ecx, ecx
    not ecx
    repnz scasb
    sub rdi, 1
    mov rdx, rdi
    sub rdx, rbx
    ret

; args:
; - rsi :: cstr
; modifies: rdi, rax, rbx, rcx
write:
    mov rdi, rsi
    call strlen
    syscall_write 1, rsi, rdx
    ret

; args:
; - rsi -- data
; - rdx -- len
write_len:
    syscall_write 1, rsi, rdx
    ret

; args:
; - rdi :: cstr -- filename
; returns
; rax :: cstr
section .bss
fd: resq 1
length: resq 1
section .text
read_file:
    syscall_open rdi, 0, 0
    mov [fd], rax
    syscall_lseek [fd], 0, SEEK_END
    mov [length], rax
    add rax, 1 ; for final zero
    call allocate
    mov rbx, rax
    syscall_lseek [fd], 0, SEEK_SET
    syscall_read [fd], rbx, [length]
    syscall_close [fd]
    mov rax, rbx
    ret

%macro brk_allocate_exact 1
    syscall_brk 0
    mov [dynamic_memory], rax
    mov [next_allocation], rax
    add rax, %1
    mov rdi, rax
    mov rax, 0xc
    syscall
%endmacro

    %macro pause 0
    int 3
    %endmacro

; args:
; - rax -- amount of bytes to allocate
; modifies: rbx
; returns:
; - rax -- allocated memory
allocate:
    mov rbx, [next_allocation]
    add [next_allocation], rax
    mov rax, rbx
    ret

; args:
; - rax -- row
; - rbx -- col
; - cl -- char
set_at:
    mov rdx, [cols]
    add rdx, 1 ; because \n
    mul rdx
    add rax, rbx
    add rax, [input]
    mov [rax], cl
    ret

; args:
; - rax -- row
; - rbx -- col
; returns:
; - cl
get_at:
    cmp rax, 0
    jl .oob
    cmp rax, [rows]
    jge .oob
    cmp rbx, 0
    jl .oob
    cmp rbx, [cols]
    jge .oob
    mov rcx, [cols]
    add rcx, 1 ; because \n
    mul rcx
    add rax, rbx
    add rax, [input]
    mov cl, [rax]
    ret
.oob:
    mov cl, '#'
    ret

dfs:
    %define row 0x10
    %define col 0x18
    push rbp
    mov rbp, rsp
    sub rsp, 8
    push rbp
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    call get_at
    cmp cl, '.'
    jne dfs_ret
    mov qword [rbp-0x8], 0
dfs_up:
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    sub rax, 1
    call get_at
    cmp cl, '.'
    jne dfs_down
    or qword [rbp-0x8], 0b0001
dfs_down:
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    add rax, 1
    call get_at
    cmp cl, '.'
    jne dfs_left
    or qword [rbp-0x8], 0b0010
dfs_left:
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    sub rbx, 1
    call get_at
    cmp cl, '.'
    jne dfs_right
    or qword [rbp-0x8], 0b0100
dfs_right:
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    add rbx, 1
    call get_at
    cmp cl, '.'
    jne dfs_end
    or qword [rbp-0x8], 0b1000
dfs_end:
conn_0011:
    cmp qword [rbp-0x8], 0b0011
    jne conn_0101
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, '|'
    call set_at
    jmp conn_end
conn_0101:
    cmp qword [rbp-0x8], 0b0101
    jne conn_0110
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, 'J'
    call set_at
    jmp conn_end
conn_0110:
    cmp qword [rbp-0x8], 0b0110
    jne conn_1001
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, '7'
    call set_at
    jmp conn_end
conn_1001:
    cmp qword [rbp-0x8], 0b1001
    jne conn_1010
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, 'L'
    call set_at
    jmp conn_end
conn_1010:
    cmp qword [rbp-0x8], 0b1010
    jne conn_1100
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, 'F'
    call set_at
    jmp conn_end
conn_1100:
    cmp qword [rbp-0x8], 0b1100
    jne conn_end
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, '-'
    call set_at
conn_end:
dfs_ret:
    pop rsp
    pop rbp
    ret

solve:
    mov qword [rsp-0x10], 0
row_loop:
    mov rax, [rows]
    cmp qword [rsp-0x10], rax
    jge solve_end
    mov qword [rsp-8], 0
col_loop:
    mov rax, [cols]
    cmp qword [rsp-8], rax
    jge next_row
    sub rsp, 0x10
    call dfs
    add rsp, 0x10
    inc qword [rsp-8]
    jmp col_loop
next_row:
    inc qword [rsp-0x10]
    jmp row_loop
solve_end:
    ret

_start:
    brk_allocate_exact 1000000000
    mov rdi, input_path
    call read_file
    mov [input], rax
    mov rdi, [input]
    mov al, `\n`
    call strfind
    mov [cols], rdx
    mov rdi, [input]
    call strlen
    add rdx, 1 ; +1 for missing newline in the end
    mov rax, rdx
    mov rdx, 0
    mov rbx, [cols]
    add rbx, 1
    div rbx
    mov [rows], rax
    call solve
    mov rsi, [input]
    call write
    syscall_exit 0

section .data
    input_path: db `example.txt\0`

section .bss
    dynamic_memory: resq 1
    next_allocation: resq 1
    rows: resq 1
    cols: resq 1
    input: resq 1
