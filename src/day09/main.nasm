DEFAULT ABS

global _start

QWORD_SIZE equ 8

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
; modifies: rdi, rax, rbx, rcx, rdx
write:
    mov rdi, rsi
    call strlen
    syscall_write 1, rsi, rdx
    ret

writeln:
    syscall_write 1, str_newline, 1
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

; args:
; - rax -- row
; - rbx -- col
; returns:
; - rax -- index in connection_chars
get_at_c_idx:
    call get_at
    mov rax, 0
.loop:
    cmp rax, connection_masks_all_len
    jge .not_found
    cmp cl, [connection_chars+rax]
    je .ret
    inc rax
    jmp .loop
.ret:
    ret
.not_found:
    pause

; args:
; - rax -- row
; - rbx -- col
dfs_neighbors:
; local vars
.i equ 0x8
.row equ 0x18
.col equ 0x10
    push rbp
    mov rbp, rsp
    sub rsp, 3 * QWORD_SIZE
    push rbp
    mov qword [rbp-.i], 0
    mov [rbp-.row], rax
    mov [rbp-.col], rbx
.loop:
    cmp qword [rbp-.i], 4
    jge .ret
    mov rax, [rbp-.i]
    mov rdx, 2 * QWORD_SIZE
    mul rdx
    mov rbx, [rbp-.row]
    mov rcx, [rbp-.col]
    add rbx, [directions+rax]
    add rcx, [directions+rax+QWORD_SIZE]
    push rcx
    push rbx
    call dfs
    pop rcx
    pop rbx
    inc qword [rbp-.i]
    jmp .loop
.ret:
    pop rsp
    pop rbp
    ret

dfs:
; args
.row equ 0x10
.col equ 0x18
; local vars
.conn_mask equ 0x8
.direction_idx equ 0x10
.only_deduced equ 0x18
.i equ 0x20
    push rbp
    mov rbp, rsp
    sub rsp, 4 * QWORD_SIZE
    push rbp
    mov rax, [rbp+.row]
    mov rbx, [rbp+.col]
    call get_at
    cmp cl, '.'
    jne .ret
    mov byte [rbp-.only_deduced], 0
.only_deduced_loop:
    mov al, [rbp-.only_deduced]
    cmp byte [rbp-.only_deduced], 2
    jge .only_deduced_loop_end
    mov byte [rbp-.conn_mask], 0
    mov qword [rbp-.direction_idx], 0
.direction_loop:
    cmp qword [rbp-.direction_idx], 4
    jge .direction_loop_end
    mov rbx, [rbp+.row]
    mov rcx, [rbp+.col]
    mov rax, [rbp-.direction_idx]
    mov rdx, 2 * QWORD_SIZE
    mul rdx
    add rbx, [directions+rax+0]
    add rcx, [directions+rax+QWORD_SIZE]
    mov rax, rbx
    mov rbx, rcx
    call get_at_c_idx
    mov al, [connection_masks+rax]
    cmp [rbp-.only_deduced], 0
    je .skip_only_deduced_check
    cmp al, 0b1111
    jne .skip_only_deduced_check
    mov al, 0b0000
.skip_only_deduced_check:
    mov rbx, [rbp-.direction_idx]
    xor rbx, 1
    and al, [direction_mask+rbx]
    jz .direction_loop_next
    mov rax, [rbp-.direction_idx]
    mov al, [direction_mask+rax]
    or byte [rbp-.conn_mask], al
.direction_loop_next:
    inc qword [rbp-.direction_idx]
    jmp .direction_loop
.direction_loop_end:
    mov qword [rbp-.i], 0
.conn_loop:
    cmp qword [rbp-.i], connection_masks_len
    jge .conn_loop_end
    mov al, [rbp-.conn_mask]
    mov rdx, [rbp-.i]
    cmp al, [connection_masks+rdx]
    jne .conn_loop_next
    mov rax, [rbp+.row]
    mov rbx, [rbp+.col]
    mov cl, [connection_chars+rdx]
    call set_at
    mov rax, [rbp+.row]
    mov rbx, [rbp+.col]
    call dfs_neighbors
    jmp .conn_loop_end
.conn_loop_next:
    inc qword [rbp-.i]
    jmp .conn_loop
.conn_loop_end:
    inc byte [rbp-.only_deduced]
    jmp .only_deduced_loop
.only_deduced_loop_end:
.ret:
    pop rsp
    pop rbp
    ret

solve:
    mov qword [rsp-0x10], 0
.row_loop:
    mov rax, [rows]
    cmp qword [rsp-0x10], rax
    jge .end
    mov qword [rsp-8], 0
.col_loop:
    mov rax, [cols]
    cmp qword [rsp-8], rax
    jge .next_row
    sub rsp, 0x10
    call dfs
    add rsp, 0x10
    inc qword [rsp-8]
    jmp .col_loop
.next_row:
    inc qword [rsp-0x10]
    jmp .row_loop
.end:
    ret

calculate_answer:
; local vars
.row equ 0x8
.col equ 0x10
    mov [answer], 0
    push rbp
    mov rbp, rsp
    sub rsp, 2 * QWORD_SIZE
    push rbp
    mov qword [rbp-.row], 0
.row_loop:
    mov rax, [rows]
    cmp qword [rbp-.row], rax
    jge .row_loop_end
    mov qword [rbp-.col], 0
.col_loop:
    mov rax, [cols]
    cmp qword [rbp-.col], rax
    jge .col_loop_end
.loop_body:
    mov rax, [rbp-.row]
    mov rbx, [rbp-.col]
    call get_at_c_idx
    mov rdx, QWORD_SIZE
    mul rdx
    mov rax, [print_times+rax]
    mov rdi, rax
    mov rax, [rbp-.col]
    mov rdx, 1000
    mul rdx
    add rax, [rbp-.row]
    inc rax
    mul rdi
    add [answer], rax
.col_loop_next:
    inc qword [rbp-.col]
    jmp .col_loop
.col_loop_end:
.row_loop_next:
    inc qword [rbp-.row]
    jmp .row_loop
.row_loop_end:
.ret:
    pop rsp
    pop rbp
    ret

; args:
; - rax -- int to print
write_int:
    enter 1000, 0
    lea rdi, [rbp]
    mov byte [rdi], 0
    dec rdi
    mov byte [rdi], `\n`
.loop:
    cmp rax, 0
    je .end
    mov rdx, 0
    mov rcx, 10
    div rcx
    add rdx, '0'
    dec rdi
    mov [rdi], dl
    jmp .loop
.end:
    mov rsi, rdi
    call write
    leave
    ret

_start:
    brk_allocate_exact 1000000000
    mov qword [input_path], default_input_path
    mov rax, [rsp]
    mov [argc], rax
    ; call write_int
    mov [argi], 1
.parse_args_loop:
    mov rax, [argc]
    cmp [argi], rax
    jge .end_parse_args
    mov rax, [argi]
    mov rsi, [rsp+(rax+1)*QWORD_SIZE]
    ; call write
    ; call writeln
    cmp [rsi], '-'
    jne .not_dash
    ; todo --part2
    jmp .end_parse_arg
.not_dash:
    mov [input_path], rsi
.end_parse_arg:
    inc qword [argi]
    jmp .parse_args_loop
.end_parse_args:
    mov rdi, [input_path]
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
    call calculate_answer
    mov rax, [answer]
    call write_int
    syscall_exit 0

section .data
    default_input_path: db "example.txt", 0
    direction_names: dq str_down, str_up, str_right, str_left
    str_down: db "down", 0
    str_up: db "up", 0
    str_right: db "right", 0
    str_left: db "left", 0
    str_newline: db `\n`, 0
    directions:
        dq 1, 0
        dq -1, 0
        dq 0, 1
        dq 0, -1
    direction_mask: db 0b1000, 0b0100, 0b0010, 0b0001
    connection_chars: db '|', '-', 'F', 'L', '7', 'J', '.', '#'
    print_times: dq 2, 3, 5, 11, 7, 13, 0, 0
    connection_masks: db 0b1100, 0b0011, 0b1010, 0b0110, 0b1001, 0b0101
    connection_masks_len equ $ - connection_masks
    db 0b1111, 0b0000
    connection_masks_all_len equ $ - connection_masks

section .bss
    input_path: resq 1
    argi: resq 1
    argc: resq 1
    dynamic_memory: resq 1
    next_allocation: resq 1
    rows: resq 1
    cols: resq 1
    input: resq 1
    answer: resq 1
