/*------------------------------------------------------------------------------
*   Title:          Memory Latency
*   Description:    - 5 cycles to go to memory
*                   - 5 cycles to return data from memory to processor
*-----------------------------------------------------------------------------*/

module mem_latency
    import astuto_pkg::*;
    #()
    (
        input wire                             clk_i,
        input wire                             rst_ni,

        input wire logic                       mem_req_valid_i,  // Valid request
        input wire logic                       mem_req_i_cache_i,// 1: i_cache request, 0: data cache
        input wire logic [MEM_LINE_ADDR_W-1:0] mem_req_addr_i,   // Address input (for selecting registers)
        input wire logic                       mem_req_wr_i,     // Request is a write
        input wire logic [MEM_LINE_W-1:0]      mem_req_wr_data_i,// Data input for writing to registers

        input wire logic                       mem_res_valid_i,  // Valid response
        input wire logic                       mem_res_i_cache_i,// 1: i_cache response, 0: data cache
        input wire logic [MEM_LINE_ADDR_W-1:0] mem_res_addr_i,   // Addres output
        input wire logic [MEM_LINE_W-1:0]      mem_res_data_i,   // Data output for reading from registers

        output var logic                       mem_req_valid_o,  // Valid request
        output var logic                       mem_req_i_cache_o,// 1: i_cache request, 0: data cache
        output var logic [MEM_LINE_ADDR_W-1:0] mem_req_addr_o,   // Address input (for selecting registers)
        output var logic                       mem_req_wr_o,     // Request is a write
        output var logic [MEM_LINE_W-1:0]      mem_req_wr_data_o,// Data input for writing to registers

        output var logic                       mem_res_valid_o,  // Valid response
        output var logic                       mem_res_i_cache_o,// 1: i_cache response, 0: data cache
        output var logic [MEM_LINE_ADDR_W-1:0] mem_res_addr_o,   // Addres output
        output var logic [MEM_LINE_W-1:0]      mem_res_data_o    // Data output for reading from registers
    );

    mem_req_t [MEM_IN_LAT-1:0]  req_lat_queue_n, req_lat_queue_r;
    logic [MEM_IN_LAT-1:0]      req_type_n, req_type_r;
    mem_res_t [MEM_OUT_LAT-1:0] res_lat_queue_n, res_lat_queue_r;
    logic [MEM_IN_LAT-1:0]      res_type_n, res_type_r;

    always_comb begin: request_queue_logic
        req_lat_queue_n = req_lat_queue_r;
        req_type_n      = req_type_r;

        if(mem_req_valid_i) begin
            req_lat_queue_n[MEM_IN_LAT-1].valid = mem_req_valid_i;
            req_lat_queue_n[MEM_IN_LAT-1].addr  = mem_req_addr_i;
            req_lat_queue_n[MEM_IN_LAT-1].wr    = mem_req_wr_i;
            req_lat_queue_n[MEM_IN_LAT-1].data  = mem_req_wr_data_i;
            req_type_n[MEM_IN_LAT-1]            = mem_req_i_cache_i;
        end
        else req_lat_queue_n[MEM_IN_LAT-1].valid = 1'b0;

        for(int i = MEM_IN_LAT-1; i > 0; i--) begin
            if(req_lat_queue_r[i].valid) begin
                req_lat_queue_n[i-1] = req_lat_queue_r[i];
                req_type_n[i-1]      = req_type_r[i];
            end
            else req_lat_queue_n[i-1].valid = 1'b0;
        end
    end

    assign mem_req_valid_o   = req_lat_queue_r[0].valid;
    assign mem_req_i_cache_o = req_type_r[0];
    assign mem_req_addr_o    = req_lat_queue_r[0].addr;
    assign mem_req_wr_o      = req_lat_queue_r[0].wr;
    assign mem_req_wr_data_o = req_lat_queue_r[0].data;

    always_comb begin: response_queue_logic
        res_lat_queue_n = res_lat_queue_r;
        res_type_n      = res_type_r;

        if(mem_res_valid_i) begin
            res_lat_queue_n[MEM_OUT_LAT-1].valid = mem_res_valid_i;
            res_lat_queue_n[MEM_OUT_LAT-1].addr  = mem_res_addr_i;
            res_lat_queue_n[MEM_OUT_LAT-1].data  = mem_res_data_i;
            res_type_n[MEM_OUT_LAT-1]            = mem_res_i_cache_i;
        end
        else res_lat_queue_n[MEM_OUT_LAT-1].valid = 1'b0;

        for(int i = MEM_OUT_LAT-1; i > 0; i--) begin
            if(res_lat_queue_r[i].valid) begin
                res_lat_queue_n[i-1] = res_lat_queue_r[i];
                res_type_n[i-1]      = res_type_r[i];
            end
            else res_lat_queue_n[i-1].valid = 1'b0;
        end
    end

    assign mem_res_valid_o   = res_lat_queue_r[0].valid;
    assign mem_res_i_cache_o = res_type_r[0];
    assign mem_res_addr_o    = res_lat_queue_r[0].addr;
    assign mem_res_data_o    = res_lat_queue_r[0].data;

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            req_lat_queue_r <= '0;
            req_type_r      <= '0;
            res_lat_queue_r <= '0;
        end
        else begin
            req_lat_queue_r <= req_lat_queue_n;
            req_type_r      <= req_type_n;
            res_lat_queue_r <= res_lat_queue_n;
            res_type_r      <= res_type_n;
        end
    end

endmodule
