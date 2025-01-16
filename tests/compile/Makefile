arith_operations:
	as-riscv ../test_arith_operations.S -o test_arith_operations.o
	ld-riscv  -o test_arith_operations.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax test_arith_operations.o
	objcopy-riscv -O binary test_arith_operations.elf test_arith_operations.bin
	hexdump  -v -e '4/4 "%08x " "\n"' test_arith_operations.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> test.hex

lsu_operations:
	as-riscv ../lsu.S -o lsu.o
	ld-riscv  -o lsu.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax lsu.o
	objcopy-riscv -O binary lsu.elf lsu.bin
	hexdump  -v -e '4/4 "%08x " "\n"' lsu.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> lsu.hex
