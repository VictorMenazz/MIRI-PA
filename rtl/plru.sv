/*------------------------------------------------------------------------------
*   Title:          Pseudo Least Recently Used
*   Description:    Module to determine which set will be evicted
*-----------------------------------------------------------------------------*/

module plru
    #(
        parameter WAYS = 4  // Associativity; must be a power of 2
    ) (
        input wire logic                     clk_i,
        input wire logic                     rst_ni,
        input wire logic [$clog2(WAYS)-1:0]  access_way_i,   // Indicates which way was accessed
        output var logic [$clog2(WAYS)-1:0]  lru_way_o       // Way to replace (PLRU output)
    );

    localparam LEVELS = $clog2(WAYS);      // Number of levels in the PLRU tree

    // PLRU tree structure
    logic [WAYS-1:1] plru_tree;            // Bit vector for PLRU decisions (size: WAYS - 1)

    // Determine LRU way by traversing the PLRU tree
    always_comb begin
        lru_way_o = 0;
        for (int level = 0; level < LEVELS; level++) begin
            // Traverse tree; each bit represents a branch decision
            if (plru_tree[lru_way_o]) begin
                lru_way_o = (lru_way_o << 1) + 2; // Go to right child if 1
            end else begin
                lru_way_o = (lru_way_o << 1) + 1; // Go to left child if 0
            end
        end
    end

    // Update PLRU tree on each access to mark the accessed way as most recently used
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            plru_tree <= '0; // Reset all decisions to 0 (left)
        end else begin
            // Update the PLRU tree for the accessed way
            int pos = 1; // Start at the root of the tree
            for (int level = 0; level < LEVELS; level++) begin
                // Update path taken to the accessed way
                if (access_way_i[level]) begin
                    plru_tree[pos] <= 0;   // Mark left as least recently used if going right
                    pos = pos * 2 + 1;     // Go to right child
                end else begin
                    plru_tree[pos] <= 1;   // Mark right as least recently used if going left
                    pos = pos * 2;         // Go to left child
                end
            end
        end
    end
endmodule