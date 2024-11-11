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
    logic [31:0] data [0:4095];

    // Read operation
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            memory_array <= '{default: '0};
        end else if (we_i) begin
            // Write data to the specified address
            memory_array[addr_i] <= wdata_i;
        end
    end

    // Output data from the specified address
    always_ff @(posedge clk_i) begin
        rdata_o <= memory_array[addr_i];
    end

endmodule
