.global main
.data

a: .space 65536        # 128 * 128 * 4 bytes
b: .space 65536
c: .space 65536

.text

main:
    # Initialize stack pointer
    # la sp, stack_top

    # Initialize satp and enable user mode with sret
    # li t0, 0x8000
    # csrrw zero, satp, t0
    # csrrw zero, mepc, ra
    # sret

user_code:
    # Initialize matrices a, b, c
    #li t0, %hi(a)       # Load upper 20 bits of 'a' # TODO illegal,change the code
    #addi t0, t0, %lo(a)
    la t0, a
    #li t1, %hi(b)       # Load upper 20 bits of 'a'# TODO illegal,change the code
    #addi t1, t1, %lo(b)
    #li t2, %hi(c)       # Load upper 20 bits of 'a'# TODO illegal,change the code
    #addi t2, t2, %lo(c)
    li t0, 1       	# prepare A
    slli t0, t0, 16
    li t1, 1       	# prepare B
    slli t1, t1, 16
    li t2, 1       	# prepare C
    slli t2, t2, 16
    li t3, 128
    li t4, 0  # i

init_loop_i:
    bge t4, t3, matrix_mult
    li t5, 0  # j

init_loop_j:
    bge t5, t3, next_i
    # a[i][j] = 1, b[i][j] = 1, c[i][j] = 0
    li a0, 1
    sw a0, 0(t0)  # a[i][j] = 1
    sw a0, 0(t1)  # b[i][j] = 1
    li a0, 0
    sw a0, 0(t2)  # c[i][j] = 0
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
    li t0, 1       	# prepare C
    slli t0, t0, 16
    li t1, 1       	# prepare A
    slli t1, t1, 16
    li t2, 1       	# prepare B
    slli t2, t2, 16
    #li t0, %hi(c)       # Load upper 20 bits of 'a'# TODO illegal,change the code
    #addi t0, t0, %lo(c)
    #li t1, %hi(a)       # Load upper 20 bits of 'a'# TODO illegal,change the code
    #addi t1, t1, %lo(a)
    #li t2, %hi(b)       # Load upper 20 bits of 'a'# TODO illegal,change the code
    #addi t2, t2, %lo(b)
    li t4, 128  # i-loop limit
    li t5, 0    # i = 0

matmul_loop_i:
    bge t5, t4, end_program
    li a0, 0    # j = 0

matmul_loop_j:
    bge a0, t4, next_matmul_i
    # c[i][j] = 0
    sw zero, 0(t0)
    li a1, 0    # k = 0
    li a2, 0    # c[i][j] accumulator

matmul_loop_k:
    bge a1, t4, store_result
    # c[i][j] += a[i][k] * b[k][j]
    lw a3, 0(t1)         # a[i][k]
    lw a4, 0(t2)        # b[k][j]
    mul a5, a3, a4
    add a2, a2, a5
    # Move to next k element
    addi t1, t1, 4
    addi t2, t2, 512     # Move to next row of b
    addi a1, a1, 1
    j matmul_loop_k

store_result:
    sw a2, 0(t0)         # Store c[i][j]
    addi t0, t0, 4
    # Reset b pointer for next column
    li t2, 1       	# prepare B
    slli t2, t2, 16
    #li t2, %hi(b)       # Load upper 20 bits of 'a'# TODO illegal,change the code
    #addi t2, t2, %lo(b)
    addi t2, t2, 4
    addi a0, a0, 1
    j matmul_loop_j

next_matmul_i:
    addi t5, t5, 1
    j matmul_loop_i

end_program:
    j end_program

.section .bss
.space 1024
stack_top:

