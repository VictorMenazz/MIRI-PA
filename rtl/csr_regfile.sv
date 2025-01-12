/*------------------------------------------------------------------------------
*   Title:          CSR Register File
*   Description:    Contains satp and rm registers
*-----------------------------------------------------------------------------*/

module csr_regfile
    import astuto_pkg::*;
    #() (
        input wire                        clk_i,
        input wire                        rst_ni,

        input wire logic                  wr_rm_valid_i,
        input wire logic [1:0]            wr_rm_i,
        input wire logic [REG_W-1:0]      wr_rm_data_i,

        input wire logic                  rd_rm_valid_i,
        input wire logic [1:0]            rd_rm_i,
        output var logic [REG_W-1:0]      rd_rm_data_o,

        input wire logic                  wr_satp_valid_i,
        input wire logic [REG_W-1:0]      wr_satp_data_i,

        input wire logic                  rd_satp_valid_i,
        output var logic [REG_W-1:0]      rd_satp_data_o
    );

    logic [3:0][REG_W-1:0] rm_d, rm_q;
    logic [REG_W-1:0]      satp_d, satp_q;

    always_comb begin: rd_rm_logic
        rd_rm_data_o = '0;
        if(rd_rm_valid_i) begin
            rd_rm_data_o = rm_q[rd_rm_i];
        end
    end

    always_comb begin: rd_satp_logic
        rd_satp_data_o = '0;
        if(rd_satp_valid_i) begin
            rd_satp_data_o = satp_q;
        end
    end

    always_comb begin: update_rm_data_logic
        rm_d = rm_q;
        if(wr_rm_valid_i) begin
            rm_d[wr_rm_i] = wr_rm_data_i;
        end
    end

    always_comb begin: update_satp_data_logic
        satp_d = satp_q;
        if(wr_satp_valid_i) begin
            satp_d = wr_satp_data_i;
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : proc_ffs
	    if (~rst_ni) begin
	        rm_q   <= '0;
            satp_q <= 16'h8000;
	    end else if (wr_rm_valid_i) begin
	        rm_q   <= rm_d;
        end else if (wr_satp_valid_i) begin
            satp_q <= satp_d;
        end
    end

endmodule
