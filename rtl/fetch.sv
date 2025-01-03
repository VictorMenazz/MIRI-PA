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

        input wire exception_t                 exception_i,
        output var logic                       flush_o,

        output var [RV32-1:0]                  instruction_o,     // Instruction from memory
        output var [MEM_LINE_ADDR_W-1:0]       instruction_pc_o,  // Instruction pc
        output var logic                       instruction_val_o, // Valid instruction

        output var logic                       mem_req_valid_o,   // Valid request
        output var logic [MEM_LINE_ADDR_W-1:0] mem_req_addr_o,    // Address input (for selecting registers)
        output var logic                       mem_req_wr_o,      // Request is a write
        output var logic [MEM_LINE_W-1:0]      mem_req_wr_data_o, // Data input for writing to registers

        input wire logic                       mem_res_valid_i,  // Valid response
        input wire logic [MEM_LINE_ADDR_W-1:0] mem_res_addr_i,   // Addres output
        input wire logic [MEM_LINE_W-1:0]      mem_res_data_i    // Data output for reading from registers
    );

    logic [MEM_LINE_ADDR_W-1:0] pc_q, pc_d;
    logic [MEM_LINE_ADDR_W-1:0] addr_req_n, addr_req_r;
    logic cache_hit;
    logic [CACHE_LINE_W-1:0] cache_data;

    // Internal logic to cache


    //TLB

    // Instruction cache
    cache #() i_instr_cache
    (
        .clk_i         (clk_i          ),
        .rst_ni        (rst_ni         ),

        .rd_valid_i    ('b1            ),
        .rd_mem_addr_i (pc_q           ),
        .rd_addr_o     (               ),
        .rd_data_o     (cache_data     ),

        .wr_valid_i    (mem_res_valid_i),
        .wr_enable_i   (mem_res_valid_i),
        .wr_mem_addr_i (mem_res_addr_i ),
        .wr_data_i     (mem_res_data_i ),

        .hit_o         (cache_hit      )
    );

    always_comb begin: req_mem
        mem_req_valid_o   = '0;
        mem_req_addr_o    = '0;
        mem_req_wr_o      = '0;
        mem_req_wr_data_o = '0;

        addr_req_n        = addr_req_r;

        if (~cache_hit & (addr_req_r != pc_q)) begin
            mem_req_valid_o = '1;
            mem_req_addr_o  = pc_q;
            addr_req_n = pc_q;
        end
    end

    always_comb begin: instruction_logic
        instruction_o = '0;
        // TO-DO: missaligned handler?
        if (cache_hit) begin
            case (pc_q[3:0])
                4'b0000: instruction_o = cache_data[31:0];
                4'b0100: instruction_o = cache_data[63:32];
                4'b1000: instruction_o = cache_data[95:64];
                4'b1100: instruction_o = cache_data[127:96];
                default: instruction_o = '0;
            endcase
        end
    end

    always_comb begin: instruction_logic
        instruction_o = '0;
        // TO-DO: missaligned handler?
        if (cache_hit) begin
            case (pc_q[3:0])
                4'b0000: instruction_o = cache_data[31:0];
                4'b0100: instruction_o = cache_data[63:32];
                4'b1000: instruction_o = cache_data[95:64];
                4'b1100: instruction_o = cache_data[127:96];
                default: instruction_o = '0;
            endcase
        end
    end


    always_comb begin
        //maybe we have to flop the flush
        flush_o = 1'b0;
        if (branch_valid_i) begin// branch_target already has pc+branch or direct_jump depending if its BRANCH or JAL
            pc_d = branch_target_i;
            flush_o = 1'b1;
        end else if (exception_i.valid) begin
            pc_d = EXCEPTION_PC;
            flush_o = 1'b1;
        end else if (~cache_hit)
            pc_d = pc_q;
        else
            pc_d = pc_q + 32'd4;
    end

    always_ff @(posedge clk_i or negedge rst_ni)begin : proc_ffs
        if (~rst_ni) begin
            pc_q       <= INITIAL_PC;
            addr_req_r <= '0;
        end else begin
            pc_q       <= pc_d;
            addr_req_r <= addr_req_n;
        end
    end

    assign instruction_val_o = cache_hit;
    assign instruction_pc_o  = pc_q;

endmodule
