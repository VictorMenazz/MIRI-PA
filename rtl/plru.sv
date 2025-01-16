/*------------------------------------------------------------------------------
*   Title:          Pseudo Least Recently Used
*   Description:    Module to determine which set will be evicted
*-----------------------------------------------------------------------------*/

module plru
    import astuto_pkg::*;
    #(
        parameter WAYS = 4
    ) (
        input wire logic                     clk_i,
        input wire logic                     rst_ni,
        input wire logic [$clog2(WAYS)-1:0]  access_way_i,   // Which way was accessed
        output var logic [$clog2(WAYS)-1:0]  lru_way_o       // Way to replace
    );

    localparam LEVELS = $clog2(WAYS);      // Number of levels in the PLRU tree

    logic [WAYS-1:1] plru_tree_n, plru_tree_r;
    logic [RV32-1:0] pos;

    // Determine LRU way by traversing the PLRU tree
    always_comb begin
        lru_way_o = 0;
        for (int level = 0; level < LEVELS; level++) begin
            // Traverse tree; each bit represents a branch decision
            if (plru_tree_r[lru_way_o]) begin
                lru_way_o = (lru_way_o << 1) + 2; //right child
            end else begin
                lru_way_o = (lru_way_o << 1) + 1; // Go to left child
            end
        end
    end

    // Update PLRU tree on each access to mark the accessed way as most recently used
    always_comb begin: update_plru_tree
        plru_tree_n = plru_tree_r;
        pos = '1;

        for (int level = 0; level < LEVELS; level++) begin
            if (access_way_i[level]) begin
                plru_tree_n[pos] = 1'b0;   // Mark left as least recently used if going right
                pos = pos * 2 + 1;     // Go to right child
            end else begin
                plru_tree_n[pos] = 1'b1;   // Mark right as least recently used if going left
                pos = pos * 2;         // Go to left child
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            plru_tree_r <= '0;
        end else begin
            plru_tree_r <= plru_tree_n;
        end
    end
endmodule
