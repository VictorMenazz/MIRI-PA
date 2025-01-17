.global _start
.section .data
a: .space 65536        # 128 * 128 * 4 bytes
b: .space 65536
c: .space 65536

.section .text
_start:
    # Initialize stack pointer
    la sp, stack_top

    # Initialize satp and enable user mode with sret
    li t0, 0x8000
    csrrw zero, satp, t0
    csrrw zero, mepc, ra
    sret

user_code:
    # Initialize matrices a, b, c
    la t0, a
    la t1, b
    la t2, c
    li t3, 128
    li t4, 0  # i

init_loop_i:
    bge t4, t3, matrix_mult
    li t5, 0  # j

init_loop_j:
    bge t5, t3, next_i
    # a[i][j] = 1, b[i][j] = 1, c[i][j] = 0
    li t6, 1
    sw t6, 0(t0)  # a[i][j] = 1
    sw t6, 0(t1)  # b[i][j] = 1
    li t6, 0
    sw t6, 0(t2)  # c[i][j] = 0
    addi t0, t0, 4
    addi t1, t1, 4
    addi t2, t2, 4
    addi t5, t5, 1
    j init_loop_j

next_i:
    addi t4, t4, 1
    j init_loop_i

# Matrix Multiplication: c[i][j] = sum(a[i][k] * b[k][j])
matrix_mult:
    la t0, c
    la t1, a
    la t2, b
    li t4, 128  # i-loop limit
    li t5, 0    # i = 0

matmul_loop_i:
    bge t5, t4, end_program
    li t6, 0    # j = 0

matmul_loop_j:
    bge t6, t4, next_matmul_i
    # c[i][j] = 0
    sw zero, 0(t0)
    li t7, 0    # k = 0
    li t8, 0    # c[i][j] accumulator

matmul_loop_k:
    bge t7, t4, store_result
    # c[i][j] += a[i][k] * b[k][j]
    lw t9, 0(t1)         # a[i][k]
    lw t10, 0(t2)        # b[k][j]
    mul t11, t9, t10
    add t8, t8, t11
    # Move to next k element
    addi t1, t1, 4
    addi t2, t2, 512     # Move to next row of b
    addi t7, t7, 1
    j matmul_loop_k

store_result:
    sw t8, 0(t0)         # Store c[i][j]
    addi t0, t0, 4
    # Reset b pointer for next column
    la t2, b
    addi t2, t2, 4
    addi t6, t6, 1
    j matmul_loop_j

next_matmul_i:
    addi t5, t5, 1
    j matmul_loop_i

end_program:
    halt

.section .bss
.space 1024
stack_top:
