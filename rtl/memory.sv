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

    input wire logic                       valid_i,
    input wire logic                       word_access_i,
    input wire logic [VADDR_W-1:0]         addr_i,

    input wire logic                       wr_op_i,           // It's a write operation
    input wire logic [RV32-1:0]            wr_data_i,

    output var logic                       rd_valid_o,
    output var logic [RV32-1:0]            rd_data_o,

    output var logic                       mem_req_valid_o,   // Valid request
    output var logic [MEM_LINE_ADDR_W-1:0] mem_req_addr_o,    // Address input (for selecting registers)
    output var logic                       mem_req_wr_o,      // Request is a write
    output var logic [MEM_LINE_W-1:0]      mem_req_wr_data_o, // Data input for writing to registers

    input wire logic                       mem_res_valid_i,   // Valid response
    input wire logic [MEM_LINE_ADDR_W-1:0] mem_res_addr_i,    // Addres output
    input wire logic [MEM_LINE_W-1:0]      mem_res_data_i,    // Data output for reading from registers

    output var logic                       csr_write2_valid_o,
    output var logic [CSR_ADDR_W-1:0]      csr_write2_addr_o,
    output var logic [REG_W-1:0]           csr_write2_data_o,

    output var logic                       csr_write3_valid_o,
    output var logic [CSR_ADDR_W-1:0]      csr_write3_addr_o,
    output var logic [REG_W-1:0]           csr_write3_data_o,

    input wire logic                       satp_mode_i,       // 0 -> supervisor, 1 -> user (tlb enabled)
    input wire logic [SATP_PPN_W-1:0]      satp_ppn_i         // offset to translate adress
);

    logic                             cache_hit;
    logic [CACHE_LINE_W-1:0]          cache_data;
    logic [CACHE_LINE_W-1:0]          wr_data;
    logic [CACHE_LINE_BYTES-1:0]      wr_en_st;
    logic [CACHE_LINE_BYTES-1:0]      wr_enable;
    logic [3:0]                       byte_offset;

    // Internal logic to the cache
    assign wr_enable   = CACHE_LINE_BYTES'(mem_res_valid_i);
    assign byte_offset = addr_i[3:0];

    // Internal signals
    logic [PADDR_W-1:0]               tag;
    logic [PAGE_SIZE_W-1:0]           page_offset;
    logic [(PADDR_W-PAGE_SIZE_W)-1:0] paddr_tlb, paddr_ptw;
    logic [PADDR_W-1:0]               paddr;
    logic                             tlb_hit;
    logic                             page_fault;
    logic                             valid_paddr_ptw;

    logic                             tlb_write_valid;
    logic [(VADDR_W-PAGE_SIZE_W)-1:0] tlb_write_addr;
    logic [(PADDR_W-PAGE_SIZE_W)-1:0] tlb_write_data;

    // Split virtual address into VPN and offset
    assign tag         = addr_i[31:12];
    assign page_offset = addr_i[11:0];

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

        .rd_valid_i    (1'b1              ), // Always trying to read on fetch
        .rd_mem_addr_i (tag               ), // VPN as tag
        .rd_addr_o     (                  ), // Not needed for instruction TLB
        .rd_data_o     (paddr_tlb         ), // Physical page number output
        .wr_valid_i    (tlb_write_valid   ), // No writes in fetch stage (handled on miss)
        .wr_enable_i   ('1                ),
        .wr_mem_addr_i (tlb_write_addr    ),
        .wr_data_i     (tlb_write_data    ),
        .hit_o         (tlb_hit           )  // TLB hit signal
    );

    // Generate physical address and detect faults
    always_comb begin: paddr_mux
        paddr = '0;

        unique casez ({satp_mode_i, tlb_hit, valid_paddr_ptw})
            {1'b1, 1'b?, 1'b?}: paddr = addr_i[PADDR_W-1:0];
            {1'b0, 1'b1, 1'b?}: paddr = {paddr_tlb, page_offset};
            {1'b0, 1'b0, 1'b1}: paddr = {paddr_ptw, page_offset};
            default: paddr = '0;
        endcase
    end

    assign page_fault = ~tlb_hit; // Miss indicates a page fault

    page_table_walker #() i_data_ptw
    (
        .clk_i          (clk_i          ),
        .rst_ni         (rst_ni         ),

        .tlb_miss_i     (page_fault     ),
        .vaddr_i        (addr_i         ),
        .satp_ppn_i     (satp_ppn_i     ),
        .valid_paddr_o  (valid_paddr_ptw),
        .paddr_o        (paddr_ptw      ),

        .tlb_wr_valid_o (tlb_write_valid),
        .tlb_wr_vpn_o   (tlb_write_addr ),
        .tlb_wr_data_o  (tlb_write_data )
    );

    // Data cache
    cache #() i_data_cache
    (
        .clk_i         (clk_i          ),
        .rst_ni        (rst_ni         ),

        .rd_valid_i    (rd_valid_o     ),
        .rd_mem_addr_i (addr_i         ),
        .rd_addr_o     (mem_req_addr_o ),
        .rd_data_o     (cache_data     ),

        .wr_valid_i    (mem_res_valid_i),
        .wr_enable_i   (wr_enable      ),
        .wr_mem_addr_i (mem_res_addr_i ),
        .wr_data_i     (mem_res_data_i ),

        .hit_o         (cache_hit      )
    );

    always_comb begin: prepare_data_to_write
        wr_data  = '0;
        wr_en_st = '0;

        if (valid_i) begin
            if (word_access_i) begin
                // Word access
                wr_data[(byte_offset*8) +: 32] = wr_data_i;
                wr_en_st[byte_offset +: 4] = 4'b1111; // Enable 4 bytes
            end
            else begin
                // Byte access
                wr_data[(byte_offset*8) +: 8] = wr_data_i[7:0];
                wr_en_st[byte_offset] = 1'b1; // Enable 1 byte
            end
        end
    end


endmodule
