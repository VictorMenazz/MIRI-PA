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

    input wire logic                       wr_op_i, // It's a write operation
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

    logic                        cache_hit;
    logic [CACHE_LINE_W-1:0]     cache_data;
    logic [CACHE_LINE_W-1:0]     wr_data;
    logic [CACHE_LINE_BYTES-1:0] wr_en_st;
    logic [CACHE_LINE_BYTES-1:0] wr_enable;
    logic [3:0]                  byte_offset;

    // Internal logic to the cache
    assign wr_enable = CACHE_LINE_BYTES'(mem_res_valid_i);
    assign byte_offset = addr_i[3:0];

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
