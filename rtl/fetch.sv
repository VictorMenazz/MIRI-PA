/*------------------------------------------------------------------------------
*   Title:          Next Program Counter
*   Description:    Logic module to compute the next program counter to be
                    executed
*-----------------------------------------------------------------------------*/

module fetch
    import astuto_pkg::*;
    #() (
        input wire logic                       clk_i,
        input wire logic                       rst_ni,

        input wire logic                       branch_valid_i,
        input wire logic [MEM_LINE_ADDR_W-1:0] branch_target_i,
        input wire logic                       jal_valid_i,

        input wire exception_t                 exception_i,

        output var logic                       npc_valid_o,       // Valid request
        output var logic [MEM_LINE_ADDR_W-1:0] npc_o,             // Address

        output var logic                       mem_req_valid_o,   // Valid request
        output var logic [MEM_LINE_ADDR_W-1:0] mem_req_addr_o,    // Address input (for selecting registers)
        output var logic                       mem_req_wr_o,      // Request is a write
        output var logic [MEM_LINE_W-1:0]      mem_req_wr_data_o, // Data input for writing to registers

        input wire logic                       mem_res_valid_o,  // Valid response
        input wire logic [MEM_LINE_ADDR_W-1:0] mem_res_addr_o,   // Addres output
        input wire logic [MEM_LINE_W-1:0]      mem_res_data_o    // Data output for reading from registers
    );

    logic [MEM_LINE_ADDR_W-1:0] pc_q, pc_d;

    // Internal logic to cache


    //TLB

    // Instruction cache
    cache #() i_instr_cache
    (
        .clk_i         (clk_i ),
        .rst_ni        (rst_ni),

        .rd_valid_i    (),
        .rd_mem_addr_i (),
        .rd_addr_o     (),
        .rd_data_o     (),

        .wr_valid_i    (),
        .wr_enable_i   (),
        .wr_mem_addr_i (),
        .wr_data_i     (),

        .hit_o         (hit)
    )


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
