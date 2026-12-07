all: compile run waves

compile: rtl/filelist.f verif/tb_top.sv
	verilator -F rtl/filelist.f --top tb_top --binary --trace-fst --trace-structs -Wno-WIDTHTRUNC -Wno-WIDTHEXPAND -Wno-PINMISSING -Wno-ASCRANGE -Wno-SELRANGE

run:
	./obj_dir/Vtb_top

waves: waves.fst
	gtkwave waves.fst vmena_waves.gtkw &

clean:
	rm -rf *.fst obj_dir
