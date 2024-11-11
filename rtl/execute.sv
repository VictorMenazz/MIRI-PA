/*------------------------------------------------------------------------------
*   Title:          Execute Stage
*   Description:    Computing all the different operations
*-----------------------------------------------------------------------------*/

module execute
    import astuto_pkg::*;
    #() (
        input wire logic            clk_i,
        input wire logic            rst_ni,

        input var instr_t           dec_instr_i,
        input wire logic            [RV32-1:0]   rs1_i,
        input wire logic            [RV32-1:0]   rs2_i,

        output var logic            branch_res_o,
        output var logic [RV32-1:0] result_o
    );

    logic [RV32-1:0] result;
    logic branch;

    alu alu_i (
      .clk_i,
      .rst_ni,
      .instruction_i(dec_instr_i),
      .rs1_i(rs1_i),
      .rs2_i(rs2_i),
      .branch_res_o(branch),
      .result_o(result)
    );


    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            result_o     <= '0;
            branch_res_o <= '0;
        end else begin
            result_o     <= result;
            branch_res_o <= branch;
        end
    end
endmodule
