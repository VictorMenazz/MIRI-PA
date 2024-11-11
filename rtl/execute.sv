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

        output var instr_t          instr_o
    );

    logic [RV32-1:0] result;
    logic [PC_W-1:0] branch_target;
    logic branch;

    alu alu_i (
      .instruction_i    (dec_instr_i),
      .branch_val_o     (branch),
      .branch_target_o  (branch_target),
      .result_o         (result)
    );


    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
	        instr_o <= '{op: ADD,
                        fu: NOP,
                        ex: '{default: '0},
                        default: 'b0
                       };
        end else begin
            instr_o <= dec_instr_i;
            instr_o.branch_val    <= branch;
            instr_o.branch_target <= branch_target;
            instr_o.rd_data       <= result;
        end
    end
endmodule
