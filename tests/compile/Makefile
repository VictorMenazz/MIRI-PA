arith_operations:
	as-riscv ../test_arith_operations.S -o test_arith_operations.o
	ld-riscv  -o test_arith_operations.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax test_arith_operations.o
	objcopy-riscv -O binary test_arith_operations.elf test_arith_operations.bin
	#hexdump  -v -e '4/4 "%08x " "\n"' test_arith_operations.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> test.hex
	hexdump  -v -e ' "%08x " "\n"' test_arith_operations.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> test.hex
	cat test.hex

lsu_operations:
	as-riscv ../lsu.S -o lsu.o
	ld-riscv  -o lsu.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax lsu.o
	objcopy-riscv -O binary lsu.elf lsu.bin
	hexdump  -v -e '4/4 "%08x " "\n"' lsu.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> lsu.hex

matmul:
	/opt/riscv/bin/riscv32-unknown-linux-gnu-as ../../verif/performance/matmul.S -o matmul.o
	/opt/riscv/bin/riscv32-unknown-linux-gnu-ld -o matmul.elf -T riscv.ld -m elf32lriscv -nostdlib --no-relax matmul.o
	/opt/riscv/bin/riscv32-unknown-linux-gnu-objcopy -O binary matmul.elf matmul.bin
	hexdump  -v -e ' "%08x " "\n"' matmul.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> matmul.hex
	cat matmul.hex

mem_copy:
	/opt/riscv/bin/riscv32-unknown-linux-gnu-as ../../verif/performance/mem_copy.S -o mem_copy.o
	/opt/riscv/bin/riscv32-unknown-linux-gnu-ld -o mem_copy.elf -T riscv.ld -m elf32lriscv -nostdlib --no-relax mem_copy.o
	/opt/riscv/bin/riscv32-unknown-linux-gnu-objcopy -O binary mem_copy.elf mem_copy.bin
	hexdump  -v -e ' "%08x " "\n"' mem_copy.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> mem_copy.hex

buffer_sum.S:
	/opt/riscv/bin/riscv32-unknown-linux-gnu-as ../../verif/performance/buffer_sum.S -o buffer_sum.o
	/opt/riscv/bin/riscv32-unknown-linux-gnu-ld -o buffer_sum.elf -T riscv.ld -m elf32lriscv -nostdlib --no-relax buffer_sum.o
	/opt/riscv/bin/riscv32-unknown-linux-gnu-objcopy -O binary buffer_sum.elf buffer_sum.bin
	hexdump  -v -e ' "%08x " "\n"' buffer_sum.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> buffer_sum.hex

clean:
	rm *.o *.elf *.bin

buffer:
	as-riscv ../buffer.S -o buffer.o
	ld-riscv  -o buffer.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax buffer.o
	objcopy-riscv -O binary buffer.elf buffer.bin
	hexdump  -v -e '"%08x " "\n"' buffer.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> buffer.hex
	cat buffer.hex



