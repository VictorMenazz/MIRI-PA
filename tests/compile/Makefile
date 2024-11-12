arith_operations:
	riscv64-unknown-elf-as ../test_arith_operations.S -o test_arith_operations.o
	riscv64-unknown-elf-ld -o test_arith_operations.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax test_arith_operations.o
	riscv64-unknown-elf-objcopy -O binary test_arith_operations.elf test_arith_operations.bin
	hexdump -v -e '4/4 "%08x " "\n"' test_arith_operations.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> test.hex
