arith_operations:
	as-riscv ../test_arith_operations.S -o test_arith_operations.o
	ld-riscv  -o test_arith_operations.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax test_arith_operations.o
	objcopy-riscv -O binary test_arith_operations.elf test_arith_operations.bin
	hexdump  -v -e '4/4 "%08x " "\n"' test_arith_operations.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> test.hex

matmul:
	/opt/riscv/bin/riscv32-unknown-linux-gnu-as ../../verif/performance/matmul.S -o matmul.o
	/opt/riscv/bin/riscv32-unknown-linux-gnu-ld -o matmul.elf -T riscv.ld -m elf32lriscv -nostdlib --no-relax matmul.o
	/opt/riscv/bin/riscv32-unknown-linux-gnu-objcopy -O binary matmul.elf matmul.bin
	hexdump  -v -e ' "%08x " "\n"' matmul.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> matmul.hex

lsu_operations:
	as-riscv ../lsu.S -o lsu.o
	ld-riscv  -o lsu.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax lsu.o
	objcopy-riscv -O binary lsu.elf lsu.bin
	hexdump  -v -e '4/4 "%08x " "\n"' lsu.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> lsu.hex

clean:
	rm *.o *.elf *.bin
