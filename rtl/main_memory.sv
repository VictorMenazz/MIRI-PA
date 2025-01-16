/*------------------------------------------------------------------------------
*   Title:          Main Memory
*   Description:    Main Memory module
*-----------------------------------------------------------------------------*/

module main_memory
    import astuto_pkg::*;
    #()
(
    input wire logic                       clk_i,        // Clock signal
    input wire logic                       rst_ni,       // Active-low reset

    input wire logic                       req_valid_i,  // Valid request
    input wire logic                       req_i_cache_i,// 1: i_cache request, 0: data cache
    input wire logic [MEM_LINE_ADDR_W-1:0] req_addr_i,   // Address input (for selecting registers)
    input wire logic                       req_wr_i,     // Request is a write
    input wire logic [MEM_LINE_W-1:0]      req_wr_data_i,// Data input for writing to registers

    output var logic                       res_valid_o,  // Valid response
    output var logic                       res_i_cache_o,// 1: i_cache response, 0: data cache
    output var logic [MEM_LINE_ADDR_W-1:0] res_addr_o,   // Addres output
    output var logic [MEM_LINE_W-1:0]      res_data_o    // Data output for reading from registers
);
    // Define a 32-bit addressable array of 524288 memory positions
    // Each address is 32 bits wide
    //logic [MEM_LINE_W-1:0] data [MEM_SIZE_LINES];
    logic [31:0] data [MEM_SIZE_LINES];

    //Internal logic
    logic                       req_valid;
    logic                       req_i_cache;
    logic [MEM_LINE_ADDR_W-1:0] req_addr;
    logic                       req_wr;
    logic [MEM_LINE_W-1:0]      req_wr_data;

    logic                       res_valid;
    logic                       res_i_cache;
    logic [MEM_LINE_ADDR_W-1:0] res_addr;
    logic [MEM_LINE_W-1:0]      res_data;

    mem_latency #() i_mem_latency
    (
        .clk_i             (clk_i         ),
        .rst_ni            (rst_ni        ),

        .mem_req_valid_i   (req_valid_i   ),
        .mem_req_i_cache_i (req_i_cache_i ),
        .mem_req_addr_i    (req_addr_i[MEM_LINE_ADDR_W-1:2]),
        .mem_req_wr_i      (req_wr_i      ),
        .mem_req_wr_data_i (req_wr_data_i ),

        .mem_res_valid_i   (res_valid     ),
        .mem_res_i_cache_i (res_i_cache   ),
        .mem_res_addr_i    (res_addr      ),
        .mem_res_data_i    (res_data      ),

        .mem_req_valid_o   (req_valid     ),
        .mem_req_i_cache_o (req_i_cache   ),
        .mem_req_addr_o    (req_addr      ),
        .mem_req_wr_o      (req_wr        ),
        .mem_req_wr_data_o (req_wr_data   ),

        .mem_res_valid_o   (res_valid_o   ),
        .mem_res_i_cache_o (res_i_cache_o ),
        .mem_res_addr_o    (res_addr_o[MEM_LINE_ADDR_W-1:2]   ),
        .mem_res_data_o    (res_data_o    )
    );
    assign res_addr_o[1:0] = 0;

    // Read data from the specified address
    // TODO: missaligned??
    always_comb begin: response_data_log
        res_valid   = 1'b0;
        res_i_cache = 1'b0;
        res_addr    = '0;
        res_data    = '0;

        if(req_valid & ~req_wr) begin
            res_valid   = req_valid;
            res_i_cache = req_i_cache;
            res_addr    = req_addr;
            res_data[ 31: 0] = data[MEM_SIZE_LINES_W'(req_addr)];
            res_data[ 63:32] = data[MEM_SIZE_LINES_W'(req_addr+1)];
            res_data[ 95:64] = data[MEM_SIZE_LINES_W'(req_addr+2)];
            res_data[127:96] = data[MEM_SIZE_LINES_W'(req_addr+3)];
        end
    end

    // Read operation
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (req_valid & req_wr) begin
            // Write data to the specified address
            data[MEM_SIZE_LINES_W'(req_addr)]   <= req_wr_data[ 31: 0];
            data[MEM_SIZE_LINES_W'(req_addr+1)] <= req_wr_data[ 63:32];
            data[MEM_SIZE_LINES_W'(req_addr+2)] <= req_wr_data[ 95:64];
            data[MEM_SIZE_LINES_W'(req_addr+3)] <= req_wr_data[127:96];
        end
    end

endmodule
