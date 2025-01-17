/*------------------------------------------------------------------------------
*   Title:          Store Buffer
*   Description:    Queue to speculate on stores
*-----------------------------------------------------------------------------*/

module store_buffer
    import astuto_pkg::*;
    #(
        parameter SB_ENTRIES   = MAIN_SB_ENTRIES,
        parameter SB_ENTRIES_W = $clog2(SB_ENTRIES)
    )
(
    input wire logic               clk_i,
    input wire logic               rst_ni,

    input wire logic               push_i,         // Push to sb
    input wire logic [PADDR_W-1:0] addr_i,         // Addr to write
    input wire logic [REG_W-1:0]   data_i,         // Data to write in addr_i
    input wire logic               size_i,         // Acces_type: 1-> word, 0 -> byte

    input wire logic               rd_valid_i,     // Read operation
    input wire logic [PADDR_W-1:0] rd_addr_i,      // Address to read
    input wire logic               rd_size_i,      // Acces_type: 1-> word, 0 -> byte
    output var logic               rd_full_coll_o, // 1: all read data inside sb entry
    output var logic               rd_part_coll_o, // 1: some bytes inside sb entry
    output var logic [REG_W-1:0]   rd_data_o,      // Data requested to read

    input wire logic               pop_i,          // Pop of the head valid
    output var logic               wr_valid_o,     // Store going to the cache valid
    output var logic [PADDR_W-1:0] wr_addr_o,      // Store address
    output var logic [REG_W-1:0]   wr_data_o,      // Data to store
    output var logic               wr_size_o,      // Acces_type: 1-> word, 0 -> byte

    output var logic               sb_full_o,      // Store buffer is full
    output var logic               sb_empty_o,     // Store buffer is empty

    input wire logic               flush_sb_i,      // flush all stores
    input wire logic               cache_hit_i
);

    sb_entry_t [SB_ENTRIES-1:0] sb_entries_n, sb_entries_r;

    logic [SB_ENTRIES_W-1:0]    sb_head_n, sb_head_r;
    logic [SB_ENTRIES_W-1:0]    sb_tail_n, sb_tail_r;

    logic                       sb_full, sb_empty;

    logic [PADDR_W-1:0]         wr_end_addr, rd_end_addr;
    logic [SB_ENTRIES_W-1:0]    ptr;

    assign sb_full  = (sb_head_r == sb_tail_r) &  sb_entries_r[sb_head_r].valid;
    assign sb_empty = (sb_head_r == sb_tail_r) & ~sb_entries_r[sb_head_r].valid;

    assign sb_full_o  = sb_full;
    assign sb_empty_o = sb_empty;

    always_comb begin: push_logic
        sb_entries_n = sb_entries_r;
        sb_tail_n    = sb_tail_r;
        sb_head_n    = sb_head_r;
        wr_valid_o   = '0;
        wr_addr_o    = '0;
        wr_data_o    = '0;
        wr_size_o    = '0;

        //PUSH LOGIC
        if (push_i & ~sb_full) begin
            sb_entries_n[sb_tail_r].valid = 1'b1;
            sb_entries_n[sb_tail_r].addr  = addr_i;
            sb_entries_n[sb_tail_r].data  = data_i;
            sb_entries_n[sb_tail_r].size  = size_i;

            sb_tail_n = (sb_tail_r + 1'b1) % SB_ENTRIES;
        end

        //POP_LOGIC
        if (pop_i & ~sb_empty) begin
            wr_valid_o = 1'b1;
            wr_addr_o  = sb_entries_r[sb_head_r].addr;
            wr_data_o  = sb_entries_r[sb_head_r].data;
            wr_size_o  = sb_entries_r[sb_head_r].size;

            if(cache_hit_i) begin
                sb_entries_n[sb_head_r].valid = 1'b0;
                sb_head_n = (sb_head_r + 1'b1) % SB_ENTRIES;
            end
        end
    end

    // READ COLLISION LOGIC
    always_comb begin: read_coll_logic
        rd_full_coll_o = '0;
        rd_part_coll_o = '0;
        rd_data_o      = '0;
        wr_end_addr    = '0;
        rd_end_addr    = '0;
        ptr            = '0;

        if(rd_valid_i) begin
            for(int i = 0; i < SB_ENTRIES; i++) begin
                ptr = sb_tail_r - 1 - i;
                if(sb_entries_r[ptr].valid) begin
                    wr_end_addr = sb_entries_r[ptr].addr + ((1'b1 << (sb_entries_r[ptr].size & 4'h2)) - 1);
                    rd_end_addr = rd_addr_i              + ((1'b1 << (rd_size_i              & 4'h2)) - 1);

                    // Full collision check
                    if(rd_addr_i >= sb_entries_r[ptr].addr & rd_end_addr <= wr_end_addr) begin
                        rd_full_coll_o = 1'b1;

                        if(rd_size_i) begin
                            rd_data_o      = sb_entries_r[ptr].data;
                        end
                        else begin
                            rd_data_o      = REG_W'(sb_entries_r[ptr].data[(rd_addr_i[3:0]*8) +: 8]);
                        end
                        break;
                    end

                    // Partial collision check
                    if((rd_addr_i   >= sb_entries_r[ptr].addr & rd_addr_i   <= wr_end_addr) |
                       (rd_end_addr >= sb_entries_r[ptr].addr & rd_end_addr <= wr_end_addr)) begin
                        rd_part_coll_o = 1'b1;
                        break;
                    end
                end
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin : proc_ffs
        if (~rst_ni) begin
            sb_entries_r <= '0;
            sb_head_r    <= '0;
            sb_tail_r    <= '0;
        end
        else if (flush_sb_i) begin
            for(int i = 0; i < SB_ENTRIES; i++) begin
                sb_entries_r[i].valid <= '0;
            end
            sb_head_r    <= '0;
            sb_tail_r    <= '0;
        end
        else begin
            sb_entries_r <= sb_entries_n;
            sb_head_r    <= sb_head_n;
            sb_tail_r    <= sb_tail_n;
        end
    end

endmodule
