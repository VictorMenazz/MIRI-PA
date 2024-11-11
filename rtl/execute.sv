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

        output var logic            branch_val_o,
        output var logic [RV32-1:0] result_o
    );

    logic [RV32-1:0] result;
    logic branch;

    alu alu_i (
      .instruction_i(dec_instr_i),
      .branch_val_o(branch),
      .result_o(result)
    );


    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            result_o     <= '0;
            branch_val_o <= '0;
        end else begin
            result_o     <= result;
            branch_val_o <= branch;
        end
    end
endmodule
