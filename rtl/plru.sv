/*------------------------------------------------------------------------------
*   Title:          Pseudo Least Recently Used
*   Description:    Module to determine which set will be evicted
*-----------------------------------------------------------------------------*/

module plru
    #(
        parameter WAYS = 1  // Number of ways; adaptable for any associativity level
    ) (
        input wire logic                    clk_i,
        input wire logic                    rst_ni,
        input wire logic [WAYS-1:0]         access_i, // One-hot access signal for each way
        output var logic [$clog2(WAYS)-1:0] lru_way_o // Way to replace
    );

    // PLRU state array
    logic [WAYS-1:0] plru_bits_n, plru_bits_r;

    // Find the LRU way based on the PLRU bits (first zero entry in plru_bits array)
    always_comb begin
        lru_way_o = '0;
        for (int i = 0; i < WAYS; i++) begin
            if (!plru_bits[i]) begin
                lru_way_o = i;
                break;
            end
        end
    end

    // Update the PLRU state based on the access input
    //TODO: well ordered the ways
    always_comb begin
        plru_bits_n = '0;
        for (int i = 0; i < WAYS; i++) begin
            if (access_i[i]) begin
                // Set the accessed way as most recently used (1)
                plru_bits_n[i] = 1'b1;
            end
            break;
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            // On reset, initialize all PLRU bits to zero (all ways are "least recently used")
            plru_bits_r <= '0;
        end else begin
            plru_bits_r <= plru_bits_n;
        end
    end
endmodule
