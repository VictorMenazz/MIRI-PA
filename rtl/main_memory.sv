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
    input wire logic [MEM_LINE_ADDR_W-1:0] req_addr_i,   // Address input (for selecting registers)
    input wire logic                       req_wr_i,     // Request is a write
    input wire logic [MEM_LINE_W-1:0]      req_wr_data_i,// Data input for writing to registers

    output var logic                       res_valid_o,  // Valid response
    output var logic [MEM_LINE_ADDR_W-1:0] res_addr_o,   // Addres output
    output var logic [MEM_LINE_W-1:0]      res_data_o    // Data output for reading from registers
);
    // Define a 32-bit addressable array of 4096 memory positions
    // Each address is 32 bits wide
    logic [MEM_SIZE-1:0][BYTE-1:0] data;

    //Internal logic
    logic                       req_valid;
    logic [MEM_LINE_ADDR_W-1:0] req_addr;
    logic                       req_wr;
    logic [MEM_LINE_W-1:0]      req_wr_data;

    logic                       res_valid;
    logic [MEM_LINE_ADDR_W-1:0] res_addr;
    logic [MEM_LINE_W-1:0]      res_data;

    mem_latency #() i_mem_latency
    (
        .clk_i             (clk_i         ),
        .rst_ni            (rst_ni        ),

        .mem_req_valid_i   (req_valid_i   ),
        .mem_req_addr_i    (req_addr_i    ),
        .mem_req_wr_i      (req_wr_i      ),
        .mem_req_wr_data_i (req_wr_data_i ),

        .mem_res_valid_i   (res_valid     ),
        .mem_res_addr_i    (res_addr      ),
        .mem_res_data_i    (res_data      ),

        .mem_req_valid_o   (req_valid     ),
        .mem_req_addr_o    (req_addr      ),
        .mem_req_wr_o      (req_wr        ),
        .mem_req_wr_data_o (req_wr_data   ),

        .mem_res_valid_o   (res_valid_o   ),
        .mem_res_addr_o    (res_addr_o    ),
        .mem_res_data_o    (res_data_o    )
    );

    // Read data from the specified address
    // TODO: missaligned??
    always_comb begin: response_data_log
        res_valid = 1'b0;
        res_addr  = '0;
        res_data  = '0;

        if(req_valid) begin
            res_valid = req_valid;
            res_addr  = req_addr;
            res_data  = data[req_addr+:MEM_LINE_BYTES];
        end
    end

    // Read operation
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            for(int i = 0; i < MEM_SIZE; i++) begin
                data[i] <= '0;
            end
        end
        else if (req_wr) begin
            // Write data to the specified address
            data[req_addr[MEM_LINE_ADDR_W-1:2]+:MEM_LINE_BYTES] <= req_wr_data;
        end
    end

endmodule
