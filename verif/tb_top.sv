module tb_top;
	import astuto_pkg::*;

	// Parameters
	logic clk = 0;
	logic rst_n = 0;

	// Instantiate the DUT (Device Under Test)
	soc dut (
	    .clk_i      (clk),
	    .rst_ni     (rst_n)
	);

	// Test sequence
	initial begin
		$dumpfile("waves.fst");
		$dumpvars(0, tb_top);
		$display("Loading memory...");
		//$readmemh("tests/compile/test.hex", dut.i_main_memory.data, 36864); //0x1000
		//$readmemh("tests/compile/test.hex", dut.i_main_memory.data, 9216); //0x1000
        $readmemh("tests/compile/matmul.hex", dut.i_main_memory.data, 9216); //0x1000
        //$readmemh("verif/performance/firmware.hex", dut.i_main_memory.data, 4096); //0x1000

	    // Apply reset for 20ns
	    #200ps
		rst_n = 1;

	    // Run simulation for 200ns
	    #2000000ps
        //$writememh("output_dcache.hex",  dut.i_astuto_core.memory_stage.i_data_cache.cache_mem_r);
        //$writememh("output_icache.hex",  dut.i_astuto_core.fetch_stage.i_instr_cache.cache_mem_r);
		$finish();
        $writememh("output_mem.hex",  dut.i_main_memory.data);
	end

	always #100ps clk = ~clk;

endmodule

