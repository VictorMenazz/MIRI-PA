/*------------------------------------------------------------------------------
*   Title:          System On a Chip
*   Description:    Connects Astuto with the main memory
*-----------------------------------------------------------------------------*/

module soc
    import astuto_pkg::*;
    #() (
        input wire logic clk_i,
        input wire logic rst_ni
    );

    logic                       req_valid;
    logic                       req_i_cache;
    logic [MEM_LINE_ADDR_W-1:0] req_addr;
    logic                       req_wr;
    logic [MEM_LINE_W-1:0]      req_wr_data;

    logic                       res_valid;
    logic                       res_i_cache;
    logic [MEM_LINE_ADDR_W-1:0] res_addr;
    logic [MEM_LINE_W-1:0]      res_data;

    astuto #() i_astuto_core
    (
        .clk_i         (clk_i      ),
        .rst_ni        (rst_ni     ),

        .req_valid_o   (req_valid  ),
        .req_i_cache_o (req_i_cache),
        .req_addr_o    (req_addr   ),
        .req_wr_o      (req_wr     ),
        .req_wr_data_o (req_wr_data),

        .res_valid_i   (res_valid  ),
        .res_i_cache_i (res_i_cache),
        .res_addr_i    (res_addr   ),
        .res_data_i    (res_data   )
    );

    main_memory #() i_main_memory
    (
        .clk_i         (clk_i      ),
        .rst_ni        (rst_ni     ),

        .req_valid_i   (req_valid  ),
        .req_i_cache_i (req_i_cache),
        .req_addr_i    (req_addr   ),
        .req_wr_i      (req_wr     ),
        .req_wr_data_i (req_wr_data),

        .res_valid_o   (res_valid  ),
        .res_i_cache_o (res_i_cache),
        .res_addr_o    (res_addr   ),
        .res_data_o    (res_data   )
    );

endmodule
