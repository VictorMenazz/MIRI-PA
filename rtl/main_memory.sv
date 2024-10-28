/*------------------------------------------------------------------------------
*   Title:          Main Memory
*   Description:    Main Memory module
*-----------------------------------------------------------------------------*/

module main_memory (
    input wire                          clk_i,  // Clock signal
    input wire                          rst_ni, // Active-low reset
    input wire [astuto_pkg::PC_W-1:0]   addr_i, // Address input (for selecting registers)
    input wire [astuto_pkg::RV32-1:0]   wdata_i,// Data input for writing to registers
    input wire                          we_i,   // Write enable signal
    output var [astuto_pkg::RV32-1:0]   rdata_o // Data output for reading from registers
);
    // Define a 32-bit addressable array of 4096 memory positions
    // Each address is 32 bits wide
    logic [31:0] memory_array [0:4095];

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
