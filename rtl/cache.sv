/*------------------------------------------------------------------------------
*   Title:          Cache Memory
*   Description:    Cache
*-----------------------------------------------------------------------------*/

module cache
    import astuto_pkg::*;
    #(
        parameter CACHE_LINE = CACHE_LINE_W, //bits
        parameter CACHE_L_B  = CACHE_LINE_BYTES,
        parameter ADDR_W     = MEM_LINE_ADDR_W,
        parameter SETS       = 4,
        parameter WAYS       = 1
    ) (
        input wire logic                        clk_i,
        input wire logic                        rst_ni,

        input wire logic                        rd_valid_i,
        input wire logic [ADDR_W-1:0]           rd_mem_addr_i,
        output var logic [ADDR_W-1:0]           rd_addr_o, //for eviction
        output var logic [CACHE_LINE-1:0]       rd_data_o,

        input wire logic                        wr_valid_i,
        input wire logic [CACHE_L_B-1:0]        wr_enable_i,
        input wire logic [ADDR_W-1:0]           wr_mem_addr_i,
        input wire logic [CACHE_LINE-1:0]       wr_data_i,
        input wire logic                        wr_from_mem_i,

        output var logic                        evict_valid_o,

        output var logic                        hit_o
    );

    // Local parameters for address decoding
    localparam SET_INDEX_W     = $clog2(SETS);                  // Bits for set index
    localparam OFFSET_W        = $clog2(CACHE_L_B); // Bits for offset within a cache line
    localparam TAG_W           = ADDR_W - OFFSET_W;    // Bits for tag
    localparam SAFE_CLOG2_WAYS = (WAYS > 1) ? $clog2(WAYS) : 1;

    typedef struct packed {
        logic                    valid;
        logic                    dirty;
        logic [TAG_W-1:0]        tag;
        logic [CACHE_LINE-1:0]   data;
    } cache_line_t;

    cache_line_t [WAYS-1:0][SETS-1:0] cache_mem_r, cache_mem_n;

    // Internal variables
    logic [TAG_W-1:0]                     tag_rd, tag_wr;
    logic [SET_INDEX_W-1:0]               set_idx_rd, set_idx_wr;
    logic [SETS-1:0][SAFE_CLOG2_WAYS-1:0] set_evict_way; // Way selected by PLRU
    logic [WAYS-1:0]                      access_way;    // One-hot access signal for PLRU update

    logic rd_hit;
    logic wr_hit;

    // Split the input address into tag, index, and offset
    assign tag_rd     = rd_mem_addr_i[OFFSET_W +: TAG_W];
    assign set_idx_rd = rd_mem_addr_i[OFFSET_W +: SET_INDEX_W];
    assign tag_wr     = wr_mem_addr_i[OFFSET_W +: TAG_W];
    assign set_idx_wr = wr_mem_addr_i[OFFSET_W +: SET_INDEX_W];

    // Generate block to instantiate PLRU modules for each set
    genvar i;
    generate
        if (WAYS > 1) begin
            for (i = 0; i < SETS; i++) begin : g_plru_instances
                plru #(
                    .WAYS(WAYS)
                ) i_plru (
                    .clk_i        ( clk_i                                                     ),
                    .rst_ni       ( rst_ni                                                    ),
                    .access_way_i ( (set_idx_rd == i) || (set_idx_wr == i ) ? access_way : '0 ),  // Only update the accessed set
                    .lru_way_o    ( set_evict_way[i]                                          )
                );
            end
        end
        else begin
            assign set_evict_way = '0;
        end
    endgenerate

    // Read Operation
    always_comb begin: read_operation_logic
        rd_data_o     = '0;
        rd_addr_o     = '0;
        evict_valid_o = '0;
        rd_hit        = 1'b0;

        if (rd_valid_i) begin
            for (int way = 0; way < WAYS; ++way) begin
                if (cache_mem_r[way][set_idx_rd].valid & cache_mem_r[way][set_idx_rd].tag == tag_rd) begin
                    rd_data_o = cache_mem_r[way][set_idx_rd].data;
                    rd_hit    = 1'b1;
                    break;
                end
                else if (cache_mem_r[way][set_idx_rd].valid & cache_mem_r[way][set_idx_rd].dirty) begin
                    evict_valid_o = 1'b1;
                    rd_data_o = cache_mem_r[way][set_idx_rd].data;
                    rd_addr_o = {cache_mem_r[way][set_idx_rd].tag, {OFFSET_W{1'b0}}};
                end
            end
        end
        else if(wr_valid_i) begin
            if (WAYS > 1) begin
                for (int way = 0; way < WAYS; ++way) begin
                    if (set_evict_way[way]) begin
                        if (cache_mem_r[way][set_idx_wr].valid & cache_mem_r[way][set_idx_wr].tag != tag_wr
                            & cache_mem_r[way][set_idx_wr].dirty) begin
                            rd_data_o = cache_mem_r[way][set_idx_wr].data;
                            rd_addr_o = {cache_mem_r[way][set_idx_wr].tag, {OFFSET_W{1'b0}}};
                            evict_valid_o = 1'b1;
                            break;
                        end
                    end
                end
            end
            else begin
                if (cache_mem_r[0][set_idx_wr].valid & cache_mem_r[0][set_idx_wr].tag != tag_wr
                    & cache_mem_r[0][set_idx_wr].dirty) begin
                    rd_data_o = cache_mem_r[0][set_idx_wr].data;
                    rd_addr_o = {cache_mem_r[0][set_idx_wr].tag, {OFFSET_W{1'b0}}};
                    evict_valid_o = 1'b1;
                end
            end
        end
    end

    // Write Operation
    always_comb begin: write_operation_logic
        wr_hit      = 1'b0;
        access_way  = '0;
        cache_mem_n = cache_mem_r;

        if (wr_valid_i) begin
            // Write to the cache if valid
            if (wr_from_mem_i) begin
                if (WAYS > 1) begin
                    for (int way = 0; way < WAYS; ++way) begin
                        if (set_evict_way[way]) begin
                            // Cache miss - replace line using selected way from PLRU
                            cache_mem_n[way][set_idx_wr].valid = 1'b1;
                            cache_mem_n[way][set_idx_wr].dirty = 1'b0;
                            cache_mem_n[way][set_idx_wr].tag   = tag_wr;
                            cache_mem_n[way][set_idx_wr].data  = wr_data_i;
                            access_way[way] = 1; // Update PLRU for selected way
                        end
                    end
                end
                else begin
                    cache_mem_n[0][set_idx_wr].valid = 1'b1;
                    cache_mem_n[0][set_idx_wr].dirty = 1'b0;
                    cache_mem_n[0][set_idx_wr].tag   = tag_wr;
                    cache_mem_n[0][set_idx_wr].data  = wr_data_i;
                end
            end
            else begin
                for (int way = 0; way < WAYS; ++way) begin
                    if (cache_mem_r[way][set_idx_wr].valid & cache_mem_r[way][set_idx_wr].tag == tag_wr) begin
                        cache_mem_n[way][set_idx_wr].dirty = 1'b1;
                        // Write data based on wr_enable_i
                        for (int i = 0; i < CACHE_L_B; i++) begin
                            if (wr_enable_i[i]) begin
                                cache_mem_n[way][set_idx_wr].data[(i * 8) +: 8] = wr_data_i[(i * 8) +: 8];
                            end
                        end
                        wr_hit = 1'b1;
                        break;
                    end
                end
            end
        end

        if (evict_valid_o) begin
            if (rd_valid_i) begin
                for (int way = 0; way < WAYS; ++way) begin
                    if (cache_mem_r[way][set_idx_rd].valid & cache_mem_r[way][set_idx_rd].dirty) begin
                        cache_mem_n[way][set_idx_rd].valid = 1'b0;
                    end
                end
            end
            else if (wr_valid_i) begin
                for (int way = 0; way < WAYS; ++way) begin
                    if (cache_mem_r[way][set_idx_wr].valid & cache_mem_r[way][set_idx_wr].tag != tag_wr
                            & cache_mem_r[way][set_idx_wr].dirty) begin
                            cache_mem_n[way][set_idx_wr].valid = 1'b0;
                    end
                end
            end
        end
    end

    assign hit_o = rd_hit | wr_hit;

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            cache_mem_r <= '0;
        end else begin
            cache_mem_r <= cache_mem_n;
        end
    end

endmodule
