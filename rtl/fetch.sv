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
        input wire logic                       branch_not_taken_i,
        input wire logic                       prediction_i,
        input wire logic [RV32-1:0]            target_i,
        input wire logic [RV32-1:0]            predict_pc_i,
        input wire logic [RV32-1:0]            culprit_pc_i,

        input wire exception_t                 exception_i,
        input wire logic                       rob_full_i,
        output var logic                       flush_o,

        output var [RV32-1:0]                  instruction_o,     // Instruction from memory
        output var [RV32-1:0]                  instruction_pc_o,  // Instruction pc
        output var [RV32-1:0]                  instruction_pc_prd_o,  // Instruction pc
        output var logic                       instruction_val_o, // Valid instruction
        output var logic                       instruction_prd_o, // Did we predict something

        output var logic                       mem_req_valid_o,   // Valid request
        output var logic [PADDR_W-1:0]         mem_req_addr_o,    // Address input (for selecting registers)
        output var logic                       mem_req_wr_o,      // Request is a write
        output var logic [MEM_LINE_W-1:0]      mem_req_wr_data_o, // Data input for writing to registers

        input wire logic                       mem_res_valid_i,   // Valid response
        input wire logic [PADDR_W-1:0]         mem_res_addr_i,    // Addres output
        input wire logic [MEM_LINE_W-1:0]      mem_res_data_i,    // Data output for reading from registers

        input wire logic                       satp_mode_i,       // 0 -> supervisor, 1 -> user (tlb enabled)
        input wire logic [SATP_PPN_W-1:0]      satp_ppn_i         // offset to translate adress
    );

    logic [RV32-1:0]             pc_q, pc_d;
    logic [RV32-1:0]             addr_req_n, addr_req_r;
    logic                        cache_hit;
    logic [CACHE_LINE_W-1:0]     cache_data;
    logic [CACHE_LINE_BYTES-1:0] wr_enable;

    // Internal logic to the cache
    assign wr_enable = {CACHE_LINE_BYTES{mem_res_valid_i}};

    //Instruction TLB
    // Internal signals
    logic [PADDR_W-1:0]               tag;
    logic [PAGE_SIZE_W-1:0]           page_offset;
    logic [(PADDR_W-PAGE_SIZE_W)-1:0] paddr_tlb;
    logic [PADDR_W-1:0]               paddr, paddr_ptw;
    logic                             tlb_hit;
    logic                             page_fault;
    logic                             valid_paddr_ptw;

    logic                             tlb_write_valid;
    logic [(VADDR_W-PAGE_SIZE_W)-1:0] tlb_write_addr;
    logic [(PADDR_W-PAGE_SIZE_W)-1:0] tlb_write_data;

    logic                       predict;
    logic [RV32-1:0]            predict_pc;

    // Split virtual address into VPN and offset
    assign tag         = pc_q[31:12];
    assign page_offset = pc_q[11:0];

    // Instruction TLB instantiation
    cache #(
        .CACHE_LINE (TLB_PPN_W            ),  // Store only PPN (8 bits)
        .CACHE_L_B  (TLB_PPN_W/8          ),
        .ADDR_W     (VADDR_W - PAGE_SIZE_W),
        .SETS       (TLB_SETS             ),
        .WAYS       (TLB_WAYS             )
    ) i_itlb (
        .clk_i         (clk_i             ),
        .rst_ni        (rst_ni            ),

        .rd_valid_i    (1'b1              ), // Always trying to read on fetch
        .rd_mem_addr_i (tag               ), // VPN as tag
        .rd_addr_o     (                  ), // Not needed for instruction TLB
        .rd_data_o     (paddr_tlb         ), // Physical page number output
        .wr_valid_i    (tlb_write_valid   ), // No writes in fetch stage (handled on miss)
        .wr_enable_i   (1'b1              ),
        .wr_mem_addr_i (tlb_write_addr    ),
        .wr_data_i     (tlb_write_data    ),
        .wr_from_mem_i (1'b1              ),
        .evict_valid_o (                  ),
        .hit_o         (tlb_hit           )  // TLB hit signal
    );

    // Generate physical address and detect faults
    always_comb begin: paddr_mux
        paddr = '0;

        unique casez ({satp_mode_i, tlb_hit, valid_paddr_ptw})
            {1'b0, 1'b?, 1'b?}: paddr = pc_q[PADDR_W-1:0];
            {1'b1, 1'b1, 1'b?}: paddr = {paddr_tlb, page_offset};
            {1'b1, 1'b0, 1'b1}: paddr = {paddr_ptw[7:0], page_offset};
            default: paddr = '0;
        endcase
    end

    assign page_fault = ~tlb_hit; // Miss indicates a page fault

    //TODO:
    // - Save the faulting PC to rm0
    // - Save faulting @ to rm1
    // - [optional] save additional info to rm2 that your mini-os may need
    // - Jump to physical address 0x2000
    // - Switch from user-mode to supervisor mode by flipping bit 0 of rm4

    page_table_walker #() i_instr_ptw
    (
        .clk_i          (clk_i          ),
        .rst_ni         (rst_ni         ),

        .tlb_miss_i     (page_fault     ),
        .vaddr_i        (pc_q           ),
        .satp_ppn_i     (satp_ppn_i     ),
        .valid_paddr_o  (valid_paddr_ptw),
        .paddr_o        (paddr_ptw      ),

        .tlb_wr_valid_o (tlb_write_valid),
        .tlb_wr_vpn_o   (tlb_write_addr ),
        .tlb_wr_data_o  (tlb_write_data )
    );

    // TODO: depending on mode (user, root) take paddr or directly pc
    // so we need to change the width of the pc

    // Instruction cache
    cache #() i_instr_cache
    (
        .clk_i         (clk_i                ),
        .rst_ni        (rst_ni               ),

        .rd_valid_i    ('b1                  ),
        .rd_mem_addr_i (paddr[15:0]          ),
        .rd_addr_o     (                     ), // Not needed for instruction cache
        .rd_data_o     (cache_data           ),

        .wr_valid_i    (mem_res_valid_i      ),
        .wr_enable_i   (wr_enable            ),
        .wr_mem_addr_i (mem_res_addr_i[15:0] ),
        .wr_data_i     (mem_res_data_i       ),
        .wr_from_mem_i (1'b1                 ),

        .evict_valid_o (                     ),

        .hit_o         (cache_hit            )
    );

    always_comb begin: req_mem
        mem_req_valid_o   = '0;
        mem_req_addr_o    = '0;
        mem_req_wr_o      = '0;
        mem_req_wr_data_o = '0;

        addr_req_n        = addr_req_r;

        if (~cache_hit & (addr_req_r != paddr) & ~exception_i.valid & ~branch_valid_i) begin
            mem_req_valid_o = '1;
            mem_req_addr_o  = PADDR_W'(paddr);
            addr_req_n = RV32'(paddr);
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

    bp #() i_bp
    (
        .clk_i (clk_i),
        .rst_ni (rst_ni),

        .branch_valid_i(branch_valid_i),
        .misspredict_i (target_i != predict_pc_i & predict & branch_valid_i),
        .target_i(target_i),
        .culprit_pc_i(culprit_pc_i),

        .pc_i(pc_q),

        .predict_val_o(predict),
        .predict_pc_o(predict_pc)
    );

    always_comb begin
        //maybe we have to flop the flush
        flush_o = 1'b0;
        if (exception_i.valid) begin
            pc_d = EXCEPTION_PC;
            flush_o = 1'b1;
        end else if (branch_not_taken_i & prediction_i) begin
            pc_d = culprit_pc_i + 4;
            flush_o = 1'b1;
        end else if ((branch_valid_i & !prediction_i) || (target_i != predict_pc_i & predict & branch_valid_i)) begin
            pc_d = target_i;
            flush_o = 1'b1;
        end else if (~cache_hit | (satp_mode_i & ~tlb_hit) | rob_full_i)
            pc_d = pc_q;
        else if (predict) begin
            pc_d = predict_pc;
        end else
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
    assign instruction_prd_o = predict;
    assign instruction_pc_prd_o = predict_pc;

endmodule
