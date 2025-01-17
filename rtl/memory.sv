/*------------------------------------------------------------------------------
*   Title:          Memory Stage
*   Description:    Data logic (TLB, CACHE...)
*-----------------------------------------------------------------------------*/

module memory
    import astuto_pkg::*;
    #()
(
    input wire logic                       clk_i,
    input wire logic                       rst_ni,

    input wire instr_t                     instruction_i,
    input wire logic                       flush_i,

    output var instr_t                     instruction_o,
    output var instr_t                     mem_snoop_o,
    output var logic                       mem_stall_o,

    output var logic                       mem_req_valid_o,   // Valid request
    output var logic [MEM_LINE_ADDR_W-1:0] mem_req_addr_o,    // Address input (for selecting registers)
    output var logic                       mem_req_wr_o,      // Request is a write
    output var logic [MEM_LINE_W-1:0]      mem_req_wr_data_o, // Data input for writing to registers

    input wire logic                       mem_res_valid_i,   // Valid response
    input wire logic [MEM_LINE_ADDR_W-1:0] mem_res_addr_i,    // Addres output
    input wire logic [MEM_LINE_W-1:0]      mem_res_data_i,    // Data output for reading from registers

    input wire logic                       satp_mode_i,       // 0 -> supervisor, 1 -> user (tlb enabled)
    input wire logic [SATP_PPN_W-1:0]      satp_ppn_i         // offset to translate adress
);

    logic                             cache_hit;
    logic [RV32-1:0]                  addr_req_n, addr_req_r;
    logic [MEM_LINE_ADDR_W-1:0]       req_addr;
    logic                             cache_rd_valid;
    logic [CACHE_LINE_W-1:0]          cache_data;
    logic [CACHE_LINE_W-1:0]          wr_data;
    logic [CACHE_LINE_BYTES-1:0]      wr_en_st;
    logic [CACHE_LINE_BYTES-1:0]      wr_enable;
    logic [3:0]                       byte_offset;

    instr_t instr_d, instr_q;

    // Internal logic to the cache
    assign wr_enable   = {CACHE_LINE_BYTES{mem_res_valid_i}};
    assign byte_offset = instr_d.target[3:0]; // address is baked into target bits

    // Internal signals
    logic [PADDR_W-1:0]               tag;
    logic [PAGE_SIZE_W-1:0]           page_offset;
    logic [(PADDR_W-PAGE_SIZE_W)-1:0] paddr_tlb;
    logic [PADDR_W-1:0]               paddr, paddr_ptw;
    logic                             tlb_hit;
    logic                             page_fault;
    logic                             valid_paddr_ptw;
    logic                             tlb_rd_valid;

    logic                             tlb_write_valid;
    logic [(VADDR_W-PAGE_SIZE_W)-1:0] tlb_write_addr;
    logic [(PADDR_W-PAGE_SIZE_W)-1:0] tlb_write_data;

    // Split virtual address into VPN and offset
    assign tag          = instr_d.target[31:12];
    assign page_offset  = instr_d.target[11:0];

    assign tlb_rd_valid = instr_d.valid & instr_d.fu inside {STORE, LOAD};

    // Instruction TLB instantiation
    cache #(
        .CACHE_LINE (TLB_PPN_W            ),  // Store only PPN (8 bits)
        .CACHE_L_B  (TLB_PPN_W/8          ),
        .ADDR_W     (VADDR_W - PAGE_SIZE_W),
        .SETS       (TLB_SETS             ),
        .WAYS       (TLB_WAYS             )
    ) i_dtlb (
        .clk_i         (clk_i             ),
        .rst_ni        (rst_ni            ),

        .rd_valid_i    (tlb_rd_valid      ), // Always trying to read on fetch
        .rd_mem_addr_i (tag               ), // VPN as tag
        .rd_addr_o     (                  ), // Not needed for instruction TLB
        .rd_data_o     (paddr_tlb         ), // Physical page number output
        .wr_valid_i    (tlb_write_valid   ), // No writes in fetch stage (handled on miss)
        .wr_enable_i   ('1                ),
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
            {1'b0, 1'b?, 1'b?}: paddr = instr_d.target[PADDR_W-1:0];
            {1'b1, 1'b1, 1'b?}: paddr = {paddr_tlb, page_offset};
            {1'b1, 1'b0, 1'b1}: paddr = {paddr_ptw[7:0], page_offset};
            default: paddr = '0;
        endcase
    end

    assign page_fault = ~tlb_hit & tlb_rd_valid; // Miss indicates a page fault

    page_table_walker #() i_data_ptw
    (
        .clk_i          (clk_i          ),
        .rst_ni         (rst_ni         ),

        .tlb_miss_i     (page_fault     ),
        .vaddr_i        (instr_d.target ),
        .satp_ppn_i     (satp_ppn_i     ),
        .valid_paddr_o  (valid_paddr_ptw),
        .paddr_o        (paddr_ptw      ),

        .tlb_wr_valid_o (tlb_write_valid),
        .tlb_wr_vpn_o   (tlb_write_addr ),
        .tlb_wr_data_o  (tlb_write_data )
    );

    logic                        cache_wr_valid;
    logic [CACHE_LINE_BYTES-1:0] cache_wr_en;
    logic [MEM_LINE_ADDR_W-1:0]  cache_wr_addr;
    logic [CACHE_LINE_W-1:0]     cache_wr_data;
    logic                        cache_wr_from_mem;
    logic                        eviction_needed;
    // Data cache
    cache #() i_data_cache
    (
        .clk_i         (clk_i            ),
        .rst_ni        (rst_ni           ),

        .rd_valid_i    (cache_rd_valid   ),
        .rd_mem_addr_i (paddr[15:0]      ),
        .rd_addr_o     (req_addr         ),
        .rd_data_o     (cache_data       ),

        .wr_valid_i    (cache_wr_valid   ),
        .wr_enable_i   (cache_wr_en      ),
        .wr_mem_addr_i (cache_wr_addr    ),
        .wr_data_i     (cache_wr_data    ),
        .wr_from_mem_i (cache_wr_from_mem),

        .evict_valid_o (eviction_needed  ),

        .hit_o         (cache_hit        )
    );

    logic               sb_full;
    logic               sb_empty;
    logic [REG_W-1:0]   sb_rd_data;
    logic               sb_rd_full_coll;
    logic               sb_rd_part_coll;

    logic               sb_push;

    logic               sb_pop;
    logic               sb_wr_valid;
    logic [PADDR_W-1:0] sb_wr_addr;
    logic [REG_W-1:0]   sb_wr_data;
    logic               sb_wr_word;

    store_buffer #() i_store_buffer (
        .clk_i          (clk_i                             ),
        .rst_ni         (rst_ni                            ),

        .push_i         (sb_push                           ), //Push to sb
        .addr_i         (paddr                             ), //Addr to write
        .data_i         (instr_d.rs2_data                  ), //Data to write in addr_i
        .size_i         (instr_d.op == SW                  ), //Acces_type: 1-> word, 0 -> byte

        .rd_valid_i     (instr_d.valid & instr_d.fu == LOAD), //Read operation
        .rd_addr_i      (paddr                             ), //Address to read
        .rd_size_i      (instr_d.op == LW                  ), //Acces_type: 1-> word, 0 -> byte
        .rd_data_o      (sb_rd_data                        ), //Data requested to read
        .rd_full_coll_o (sb_rd_full_coll                   ), //1: all read data inside sb entry
        .rd_part_coll_o (sb_rd_part_coll                   ), //1: some bytes inside sb entry

        .pop_i          (sb_pop                            ), //Pop of the head valid
        .wr_valid_o     (sb_wr_valid                       ), //Store going to the cache valid
        .wr_addr_o      (sb_wr_addr                        ), //Store address
        .wr_data_o      (sb_wr_data                        ), //Data to store
        .wr_size_o      (sb_wr_word                        ), //Acces_type: 1-> word, 0 -> byte

        .sb_full_o      (sb_full                           ), // Store buffer is full
        .sb_empty_o     (sb_empty                          ), // Store buffer is empty

        .flush_sb_i     (                                  ),  //flush all stores
        .cache_hit_i    (cache_hit                         )
    );

    always_comb begin: req_mem
        mem_req_valid_o   = '0;
        mem_req_addr_o    = '0;
        mem_req_wr_o      = '0;
        mem_req_wr_data_o = '0;

        addr_req_n        = addr_req_r;

        if(eviction_needed & (addr_req_r != req_addr)) begin
            mem_req_valid_o     = 1'b1;
            mem_req_addr_o      = RV32'(req_addr);
            addr_req_n          = RV32'(req_addr);
            mem_req_wr_o        = 1'b1;
            mem_req_wr_data_o   = cache_data;
        end
        else if (~eviction_needed & (~cache_hit & (addr_req_r != paddr[15:0]) & (instr_d.valid & instr_d.fu inside {LOAD, STORE}))) begin
            mem_req_valid_o     = 1'b1;
            mem_req_addr_o      = RV32'(paddr[15:0]);
            addr_req_n          = RV32'(paddr[15:0]);
        end
    end

    assign cache_rd_valid = instr_d.valid & instr_d.fu == LOAD;

    always_comb begin: push_cmpl_except_logic
        mem_snoop_o           = instr_d;
        mem_snoop_o.completed = '0;
        mem_snoop_o.rd_data   = '0;
        sb_push               = '0;

        if((instr_d.fu inside {LOAD, STORE}) & (instr_d.op inside {SW, LW})
           & ((instr_d.target % 4) != 0)) begin
            mem_snoop_o.completed = 1'b1;
            mem_snoop_o.ex.valid  = 1'b1;
            mem_snoop_o.ex.cause  = 32'h00000005; // misaligned access
            mem_snoop_o.ex.tval   = instr_d.target;
        end
        else if(sb_rd_full_coll & cache_rd_valid) begin
            mem_snoop_o.completed = cache_rd_valid;
            if(instr_d.op == LW) begin
                mem_snoop_o.rd_data = sb_rd_data;
            end
            else begin
                mem_snoop_o.rd_data = RV32'(sb_rd_data[(byte_offset*8) +: 8]);
            end
        end
        else if(cache_hit & cache_rd_valid & ~sb_rd_part_coll) begin
            mem_snoop_o.completed = cache_rd_valid;
            if(instr_d.op == LW) begin
                mem_snoop_o.rd_data = cache_data[(byte_offset*8) +: 32];
            end
            else begin
                mem_snoop_o.rd_data = RV32'(cache_data[(byte_offset*8) +: 8]);
            end
        end
        else if(instr_d.fu == STORE & ~instr_d.completed & tlb_hit) begin
            if(~sb_full & ~flush_i) begin // dont push to the SB if we are flushing
                sb_push               = 1'b1;
                mem_snoop_o.completed = 1'b1;
            end
        end
    end

    always_comb begin: next_instr_logic
        instr_d     = instr_q;

        if(((instruction_o.completed == 1'b1) | (instr_q.valid == 1'b0) | (instr_q.completed == 1'b1))
           & instruction_i.valid
           & instruction_i.fu inside {LOAD, STORE}) begin
            instr_d = instruction_i;
        end
        else if(instruction_o.completed) begin
            instr_d.completed = 1'b1;
        end
    end

    assign mem_stall_o = (instr_d.valid & ~instr_d.completed &
                         ((instr_d.fu == STORE & (~tlb_hit | sb_full)) |
                         (instr_d.fu == LOAD & ~cache_hit)));

    always_comb begin: cache_write_logic
        cache_wr_valid    = '0;
        cache_wr_en       = '0;
        cache_wr_addr     = '0;
        cache_wr_data     = '0;
        cache_wr_from_mem = '0;
        sb_pop            = '0;

        if(mem_res_valid_i) begin
            cache_wr_valid    = '1;
            cache_wr_en       = wr_enable;
            cache_wr_addr     = mem_res_addr_i;
            cache_wr_data     = mem_res_data_i;
            cache_wr_from_mem = 1'b1;
        end

        else if((instr_d.valid & (sb_full & instr_d.fu == STORE)) |
                (instr_d.valid & sb_rd_part_coll & (sb_full & instr_d.fu == LOAD)) |
                (~sb_empty & (~instr_d.valid | instr_d.completed | ~(instr_d.fu inside {STORE, LOAD})))) begin
            sb_pop = 1'b1;
            cache_wr_valid = sb_wr_valid;
            cache_wr_addr  = sb_wr_addr[MEM_LINE_ADDR_W-1:0];
            if(sb_wr_word) begin
                cache_wr_en[sb_wr_addr[3:0] +: 4]        = 4'b1111;
                cache_wr_data[(sb_wr_addr[3:0]*8) +: 32] = sb_wr_data;
            end
            else begin
                cache_wr_en[sb_wr_addr[3:0]]             = 1'b1;
                cache_wr_data[(sb_wr_addr[3:0]*8) +: 8]  = sb_wr_data[7:0];
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : proc_ffs
        if (~rst_ni) begin
            addr_req_r <= '0;
	        instr_q <= '{op: ADD,
                        fu: NOP,
                        ex: '{default: '0},
                        default: 'b0
                       };
            instruction_o <= '{op: ADD,
                        fu: NOP,
                        ex: '{default: '0},
                        default: 'b0
                       };
        end
        else if(flush_i) begin
            addr_req_r <= '0;
	        instr_q <= '{op: ADD,
                        fu: NOP,
                        ex: '{default: '0},
                        default: 'b0
                       };
            instruction_o <= '{op: ADD,
                        fu: NOP,
                        ex: '{default: '0},
                        default: 'b0
                       };
        end else begin
            addr_req_r <= addr_req_n;
            instr_q    <= instr_d;
            instruction_o <= mem_snoop_o;
        end
    end


endmodule
