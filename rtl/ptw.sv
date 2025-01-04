/*------------------------------------------------------------------------------
*   Title:          Page Table Walker
*   Description:    Logic module to compute translations between virtual
                    addresses and physical ones.
*-----------------------------------------------------------------------------*/

module page_table_walker
    import astuto_pkg::*;
    #()
(
    input  logic                clk_i,
    input  logic                rst_ni,

    input  logic [VADDR_W-1:0]  vaddr_i,            // Virtual address input
    input  logic                req_valid_i,        // Request valid signal
    output logic [PADDR_W-1:0]  paddr_o,            // Physical address output
    output logic                translation_done_o, // Completion signal
    output logic                page_fault_o,       // Page fault indicator

    // TLB Update Interface
    output logic                tlb_wr_valid_o,     // Write enable for TLB
    output logic [PADDR_W-1:0]  tlb_wr_vpn_o,       // VPN to write back
    output logic [PADDR_W-1:0]  tlb_wr_data_o       // PPN to write back
);

    localparam logic [PADDR_W-1:0] DISPLACEMENT = 20'h8000; // Displacement for PA calculation

    // Internal signals
    logic [PADDR_W-1:0]     vpn;
    logic [PAGE_SIZE_W-1:0] page_offset;
    logic [PADDR_W-1:0]     translated_ppn;

    // Split Virtual Address into VPN and Offset
    assign vpn         = vaddr_i[VADDR_W-1:PAGE_SIZE_W];
    assign page_offset = vaddr_i[PAGE_SIZE_W-1:0];

    assign translated_ppn = vpn + DISPLACEMENT;

    // Output translated physical address and completion
    assign paddr_o           = {translated_ppn, page_offset};
    assign translation_done_o = req_valid_i;
    assign page_fault_o       = 1'b0; // No page faults in this basic PTW

    // TLB Update (Write the new translation)
    assign tlb_wr_valid_o = req_valid_i;
    assign tlb_wr_vpn_o   = vpn;
    assign tlb_wr_data_o  = translated_ppn;

endmodule
