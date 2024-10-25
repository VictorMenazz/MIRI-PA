module tb_top;
	import astuto_pkg::*;

	// Parameters
	logic clk;
	logic rst;
	logic [RV32-1:0] fetch_pc;

	// Instantiate the DUT (Device Under Test)
	astuto dut (
	    .clk_i      (clk),
	    .rst_ni     (rst),
	    .fetch_pc_o (fetch_pc)
	);

	// Test sequence
	initial begin
	    // Initialize clock and reset
	    clk = 0;
	    rst = 1;
	    forever begin
	      #10ns clk = ~clk;
	    end

	    // Apply reset for 20ns
	    #20 rst = 0;

	    // Run simulation for 200ns
	    #200 $finish;
	end


    main_memory #() main_memory
	(
	    .clk_i      (clk),
	    .rst_ni     (rst),
	    .addr_i     (fetch_pc),
        .wdata_i    (),
        .we_i       (),
        .rdata_o    ()
	);


endmodule

