arith_operations:
	riscv64-unknown-elf-as ../test_arith_operations.S -o test_arith_operations.o
	riscv64-unknown-elf-ld -o test_arith_operations.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax test_arith_operations.o
	riscv64-unknown-elf-elf2hex --bit-width 32 --input test_arith_operations.elf --output test_arith_operations.hex