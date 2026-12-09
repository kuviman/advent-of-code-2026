.intel_syntax noprefix

.global _start

.set syscall_read, 0
.set syscall_write, 1
.set syscall_open, 2
.set syscall_close, 3
.set syscall_exit, 0x3c
.set syscall_lseek, 8

.set SEEK_END, 2
.set SEEK_SET, 0

.text

# rdi: cstr
# modifies:
#   rbx, al, rdi, rcx
# returns:
#   rdx: length
strlen:
    mov al, 0
    jmp strfind

# rdi: cstr
# al: byte to find
# modifies:
#   rbx, rdi, rcx
# returns:
#   rdx: length
strfind:
    mov rbx, rdi
    sub ecx, ecx
    not ecx
    repnz scasb
    sub rdi, 1
    mov rdx, rdi
    sub rdx, rbx
    ret

# rsi: cstr
# modifies:
#   rdi, rax, rbx, rcx
write:
    mov rdi, rsi
    call strlen
    mov rax, syscall_write
    mov rdi, 1
    syscall
    ret

# rsi: data
# rdx: len
write_len:
    mov rax, syscall_write
    mov rdi, 1
    syscall
    ret

.macro exit code
    mov rax, syscall_exit
    mov rdi, \code
    syscall
.endm

# rdi: filename :: cstr
# returns
#   rax: pointer to data
read_file:
    # open
    mov rax, syscall_open
    mov rsi, 0
    mov rdx, 0
    syscall
    # rax = fd
    mov fd, rax
    # seek(END)
    mov rax, syscall_lseek
    mov rdi, fd
    mov rsi, 0
    mov rdx, SEEK_END
    syscall
    mov length, rax
    add rax, 1 # for final zero
    call allocate
    mov rbx, rax
    # seek(START)
    mov rax, syscall_lseek
    mov rdi, fd
    mov rsi, 0
    mov rdx, SEEK_SET
    syscall
    # read
    mov rax, syscall_read
    mov rdi, fd
    mov rsi, rbx
    mov rdx, length
    syscall
    # close
    mov rax, syscall_close
    mov rdi, fd
    syscall
    mov rax, rsi
    ret
.bss
fd: .quad 0
length: .quad 0
.text

.macro brk_allocate_exact bytes
    mov rax, 0xc
    mov rdi, 0
    syscall
    mov dynamic_memory, rax
    mov next_allocation, rax
    add rax, \bytes
    mov rdi, rax
    mov rax, 0xc
    syscall
.endm

.macro pause
    int 3
.endm

# rax: amount of bytes to allocate
# modifies:
#   rbx
# returns:
#   rax: allocated mem
allocate:
    mov rbx, next_allocation
    add next_allocation, rax
    mov rax, rbx
    ret

# rax: row, rbx: col
# cl: char
set_at:
    mov rdx, cols
    add rdx, 1 # because \n
    mul rdx
    add rax, rbx
    add rax, input
    mov [rax], cl
    ret

# rax: row, rbx: col
# returns cl
get_at:
    cmp rax, 0
    jl .oob
    cmp rax, rows
    jge .oob
    cmp rbx, 0
    jl .oob
    cmp rbx, cols
    jge .oob
    mov rcx, cols
    add rcx, 1 # because \n
    mul rcx
    add rax, rbx
    add rax, input
    mov cl, [rax]
    ret
.oob:
    mov cl, '#'
    ret

dfs:
.set row, 0x10
.set col, 0x18
    push rbp
    mov rbp, rsp
    sub rsp, 8
    push rbp
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    call get_at
    cmp cl, '.'
    jne dfs_ret
    mov qword ptr[rbp-0x8], 0
dfs_up:
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    sub rax, 1
    call get_at
    cmp cl, '.'
    jne dfs_down
    or qword ptr [rbp-0x8], 0b0001
dfs_down:
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    add rax, 1
    call get_at
    cmp cl, '.'
    jne dfs_left
    or qword ptr [rbp-0x8], 0b0010
dfs_left:
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    sub rbx, 1
    call get_at
    cmp cl, '.'
    jne dfs_right
    or qword ptr [rbp-0x8], 0b0100
dfs_right:
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    add rbx, 1
    call get_at
    cmp cl, '.'
    jne dfs_end
    or qword ptr [rbp-0x8], 0b1000
dfs_end:
conn_0011:
    cmp qword ptr [rbp-0x8], 0b0011
    jne conn_0101
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, '|'
    call set_at
    jmp conn_end
conn_0101:
    cmp qword ptr [rbp-0x8], 0b0101
    jne conn_0110
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, 'J'
    call set_at
    jmp conn_end
conn_0110:
    cmp qword ptr [rbp-0x8], 0b0110
    jne conn_1001
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, '7'
    call set_at
    jmp conn_end
conn_1001:
    cmp qword ptr [rbp-0x8], 0b1001
    jne conn_1010
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, 'L'
    call set_at
    jmp conn_end
conn_1010:
    cmp qword ptr [rbp-0x8], 0b1010
    jne conn_1100
    mov rax, [rbp+row]
    mov rbx, [rbp+col]
    mov cl, 'F'
    call set_at
    jmp conn_end
conn_1100:
    cmp qword ptr [rbp-0x8], 0b1100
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
    mov qword ptr [rsp-0x10], 0
row_loop:
    mov rax, rows
    cmp qword ptr [rsp-0x10], rax
    jge solve_end
    mov qword ptr [rsp-8], 0
col_loop:
    mov rax, cols
    cmp qword ptr [rsp-8], rax
    jge next_row
    sub rsp, 0x10
    call dfs
    add rsp, 0x10
    inc qword ptr [rsp-8]
    jmp col_loop
next_row:
    inc qword ptr [rsp-0x10]
    jmp row_loop
solve_end:
    ret

_start:
    brk_allocate_exact 1000000000
    mov rdi, OFFSET input_path
    call read_file
    mov input, rax
    mov rdi, input
    mov al, '\n'
    call strfind
    mov cols, rdx
    mov rdi, input
    call strlen
    add rdx, 1 # +1 for missing newline in the end
    mov rax, rdx
    mov rdx, 0
    mov rbx, cols
    add rbx, 1
    div rbx
    mov rows, rax
    call solve
    mov rsi, input
    call write
    exit 0
.data
input_path: .ascii "example.txt\0"

.bss
dynamic_memory: .quad 0 
next_allocation: .quad 0
rows: .quad 0
cols: .quad 0
input: .quad 0
