module npc
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,

	    output var [RV32-1:0] npc_o
    );

    logic [RV32-1:0] npc_q, npc_d;

    always_comb begin
        npc_d = npc_q + 32'd4;
    end

    always_ff @(posedge clk_i or negedge rst_ni)begin
	if (rst_ni) begin
	    npc_q <= INITIAL_PC;
	end else begin
	    npc_q <= npc_d;
    	end
    end

    assign npc_o = npc_q;
endmodule
