/*------------------------------------------------------------------------------
*   Title:          Write Back Stage
*   Description:    Storing the result of the instruction, etc
*-----------------------------------------------------------------------------*/

module writeback
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,

        input var instr_t instruction_i,
        input wire logic commit_ack,


        output var logic                  wr_rd_valid_o,
        output var logic [NUM_REGS_W-1:0] wr_rd_o,
        output var logic [REG_W-1:0]      wr_rd_data_o
    );

    always_comb begin
        if (commit_ack) begin
            wr_rd_valid_o = instruction_i.rd_val;
            wr_rd_o       = instruction_i.rd;
            wr_rd_data_o  = instruction_i.rd_data;
        end else begin
            // Super temporal
            wr_rd_valid_o = '0;
            wr_rd_o       = '0;
            wr_rd_data_o  = '0;
        end
    end
endmodule
