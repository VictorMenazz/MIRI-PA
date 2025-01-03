/*------------------------------------------------------------------------------
*   Title:          Register File
*   Description:    Contains the 32 registers
*-----------------------------------------------------------------------------*/

module regfile
    import astuto_pkg::*;
    #() (
        input wire                        clk_i,
        input wire                        rst_ni,

        input wire logic                  wr_rd_valid_i,
        input wire logic [NUM_REGS_W-1:0] wr_rd_i,
        input wire logic [REG_W-1:0]      wr_rd_data_i,

        input wire logic                  rd_rs1_valid_i,
        input wire logic [NUM_REGS_W-1:0] rd_rs1_i,
        output var logic [REG_W-1:0]      rd_rs1_data_o,

        input wire logic                  rd_rs2_valid_i,
        input wire logic [NUM_REGS_W-1:0] rd_rs2_i,
        output var logic [REG_W-1:0]      rd_rs2_data_o
    );

    logic [NUM_REGS-1:0][REG_W-1:0] registers_d, registers_q;

    always_comb begin: rd_rs1_data_logic
        rd_rs1_data_o = '0;
        if(rd_rs1_valid_i) begin
            rd_rs1_data_o = registers_q[rd_rs1_i];
        end
    end

    always_comb begin: rd_rs2_data_logic
        rd_rs2_data_o = '0;
        if(rd_rs2_valid_i) begin
            rd_rs2_data_o = registers_q[rd_rs2_i];
        end
    end

    always_comb begin: update_registers_data_logic
        registers_d = registers_q;
        if(wr_rd_valid_i) begin
            registers_d[wr_rd_i] = wr_rd_data_i;
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : proc_ffs
	    if (~rst_ni) begin
	        registers_q <= '0;
	    end else if (wr_rd_valid_i) begin
	        registers_q <= registers_d;
            registers_q[0] <= 'b0;
    	end
    end

endmodule
