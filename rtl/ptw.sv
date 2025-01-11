/*------------------------------------------------------------------------------
*   Title:          Page Table Walker
*   Description:    Logic module to compute translations between virtual
                    addresses and physical ones.
*-----------------------------------------------------------------------------*/

module page_table_walker
    import astuto_pkg::*;
    #()
(
    input wire logic                clk_i,
    input wire logic                rst_ni,

    input wire logic                tlb_miss_i,     // Request valid signal
    input wire logic [VADDR_W-1:0]  vaddr_i,        // Virtual address input
    input wire logic [RV32:0]       satp_i,         // SATP register holding the displacement
    output var logic                valid_paddr_o,  // Physical address output
    output var logic [PADDR_W-1:0]  paddr_o,        // Physical address output

    output var logic                supervisor_o,

    // TLB Update Interface
    output var logic                          tlb_wr_valid_o, // Write enable for TLB
    output var logic [PADDR_W-1:0]            tlb_wr_vpn_o,   // VPN to write back
    output var logic [PADDR_W-1:PAGE_SIZE_W]  tlb_wr_data_o   // PPN to write back
);

    // TLB miss handler state machine
    typedef enum logic [1:0] {
        IDLE_ST, TRANSLATE_ST, END_ST
    } state_t;
    state_t state_n, state_r;


    always_comb begin: FSM
        state_n = state_r;

        case(state_r)
            IDLE_ST: begin
                if (tlb_miss_i) begin
                    state_n <= TRANSLATE_ST;
                end
            end
            TRANSLATE_ST: begin
                state_n = END_ST;
            end
            END_ST: begin
                state_n = IDLE_ST;
            end
            default: state_n = IDLE_ST;
        endcase
    end

    always_comb begin: state_logic
        tlb_wr_valid_o         = '0;
        tlb_wr_vpn_o           = '0;
        tlb_wr_data_o          = '0;
        valid_paddr_o          = '0;
        paddr_o                = '0;
        switch_to_supervisor_o = '0;

        case(state_r)
            IDLE_ST: begin
                if (tlb_miss_i) begin
                    supervisor_o = 1'b1;
                end
            end
            TRANSLATE_ST: begin
                supervisor_o   = 1'b1;
                paddr_valid_o  = 1'b1;
                paddr_o        = vaddr_i + satp_i[19:0];
                tlb_wr_valid_o = 1'b1;
                tlb_wr_vpn_o   = vaddr_i[31:12];
                tlb_wr_data_o  = paddr_o[19:12];
            end
            END_ST: begin
                supervisor_o  = 1'b0;
            end
            default: begin
                tlb_wr_valid_o         = '0;
                tlb_wr_vpn_o           = '0;
                tlb_wr_data_o          = '0;
                valid_paddr_o          = '0;
                paddr_o                = '0;
                switch_to_supervisor_o = '0;
            end
        endcase
    end

    always_ff @(posedge clk_i or negedge rst_ni)begin : proc_ffs
        if (~rst_ni) begin
            state_r <= IDLE_ST;
        end else begin
            state_r <= state_n;
        end
    end

endmodule
