/*------------------------------------------------------------------------------
*   Title:          Memory Stage
*   Description:    Data logic (TLB, CACHE...)
*-----------------------------------------------------------------------------*/

module memory
    import astuto_pkg::*;
    #()
(
    input wire logic                       clk_i,        // Clock signal
    input wire logic                       rst_ni,       // Active-low reset

    input wire logic                       valid_i,
    input wire logic                       word_access_i,
    input wire logic [VADDR_W-1:0]         addr_i,

    input wire logic                       wr_en_i,
    input wire logic [RV32-1:0]            wr_data_i,

    output var logic                       rd_valid_o,
    output var logic [RV32-1:0]            rd_data_o,

    output var logic                       mem_req_valid_o,   // Valid request
    output var logic [MEM_LINE_ADDR_W-1:0] mem_req_addr_o,    // Address input (for selecting registers)
    output var logic                       mem_req_wr_o,      // Request is a write
    output var logic [MEM_LINE_W-1:0]      mem_req_wr_data_o, // Data input for writing to registers

    input wire logic                       mem_res_valid_i,  // Valid response
    input wire logic [MEM_LINE_ADDR_W-1:0] mem_res_addr_i,   // Addres output
    input wire logic [MEM_LINE_W-1:0]      mem_res_data_i    // Data output for reading from registers
);

    logic cache_hit;
    logic [CACHE_LINE_W-1:0] cache_data;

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
        .wr_enable_i   (mem_res_valid_i),
        .wr_mem_addr_i (mem_res_addr_i ),
        .wr_data_i     (mem_res_data_i ),

        .hit_o         (cache_hit      )
    );



endmodule
