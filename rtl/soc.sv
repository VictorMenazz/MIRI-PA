/*------------------------------------------------------------------------------
*   Title:          System On a Chip
*   Description:    Connects Astuto with the main memory
*-----------------------------------------------------------------------------*/

module soc
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni
    );

    logic [PC_W-1:0] fetch_pc;
    logic [RV32-1:0] fetch_instruction;

    astuto #() astuto_core
    (
	    .clk_i      (clk_i),
	    .rst_ni     (rst_ni),
        .fetch_instruction_i(fetch_instruction),
	    .fetch_pc_o (fetch_pc)
	);

    main_memory #() main_memory
	(
	    .clk_i      (clk_i),
	    .rst_ni     (rst_ni),
	    .addr_i     (fetch_pc),
        .wdata_i    (),
        .we_i       (),
        .rdata_o    (fetch_instruction)
	);

endmodule
