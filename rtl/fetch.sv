/*------------------------------------------------------------------------------
*   Title:          Next Program Counter
*   Description:    Logic module to compute the next program counter to be
                    executed
*-----------------------------------------------------------------------------*/

module fetch
    import astuto_pkg::*;
    #() (
        input wire logic            clk_i,
        input wire logic            rst_ni,
        input wire logic [RV32-1:0] branch_target,
        input wire logic            branch_val,
        input wire logic            jal_val,
        input wire exception_t      ex_i,

        output var logic            npc_val_o, // Valid request
        output var logic [MEM_LINE_ADDR_W-1:0] npc_o      // Address
    );

    logic [MEM_LINE_ADDR_W-1:0] pc_q, pc_d;

    always_comb begin
        if (branch_val)
            pc_d = pc_q + branch_target;
        else if (jal_val)
            pc_d = branch_target;
        else if (ex_i.valid)
            pc_d = EXCEPTION_PC;
        else
            pc_d = pc_q + 32'd4;
    end

    always_ff @(posedge clk_i or negedge rst_ni)begin : proc_ffs
        if (~rst_ni) begin
            pc_q <= INITIAL_PC;
        end else begin
            pc_q <= pc_d;
        end
    end

    assign npc_val_o = 1'b1;
    assign npc_o     = pc_q;

endmodule
