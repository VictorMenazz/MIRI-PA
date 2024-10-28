/*------------------------------------------------------------------------------
*   Title:          Next Program Counter
*   Description:    Logic module to compute the next program counter to be
                    executed
*-----------------------------------------------------------------------------*/

module fetch
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,
        input wire logic [RV32-1:0] fetch_instruction_i,

	    output var [RV32-1:0] npc_o
    );

    logic [RV32-1:0] pc_q, pc_d;

    always_comb begin
        pc_d = pc_q + 32'd4;
    end

    always_ff @(posedge clk_i or negedge rst_ni)begin : proc_ffs
        if (~rst_ni) begin
            pc_q <= INITIAL_PC;
        end else begin
            pc_q <= pc_d;
        end
    end

    assign npc_o = pc_q;

endmodule
