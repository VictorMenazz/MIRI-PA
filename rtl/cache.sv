/*------------------------------------------------------------------------------
*   Title:          Cache Memory
*   Description:    Cache
*-----------------------------------------------------------------------------*/

module cache
    import astuto_pkg::*;
    #(
        parameter CACHE_LINE = CACHE_LINE_W; //bits
        parameter SETS       = 4;
        parameter WAYS       = 1;
    ) (
        input wire                              clk_i,
        input wire                              rst_ni,

        input wire logic                        rd_valid_i,
        input wire logic [PADDR_W-1:0]          rd_mem_addr_i,
        output var logic [RV32-1:0]             rd_data_o,

        output var logic                        hit_o,

        input wire logic                        wr_valid_i,
        input wire logic [CACHE_LINE_BYTES-1:0] wr_enable_i,
        input wire logic [PADDR_W-1:0]          wr_mem_addr_i,
        input wire logic [RV32-1:0]             wr_data_i,

        output var logic                        fill_req_valid_o,
        output var logic [PADDR_W-1:0]          fill_req_addr_o,
        input wire logic [CACHE_LINE-1:0]       fill_res_data_i,

        output var logic                        evc_req_valid_o,
        output var logic [PADDR_W-1:0]          evc_req_addr_o,
        output var logic [CACHE_LINE-1:0]       evc_req_data_o
    );

endmodule