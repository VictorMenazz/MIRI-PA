/*------------------------------------------------------------------------------
*   Title:          Astuto Core
*   Description:    Astuto Core module
*-----------------------------------------------------------------------------*/

module astuto
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,
        output var logic                       req_valid_o,  // Valid request
        output var logic [MEM_LINE_ADDR_W-1:0] req_addr_o,   // Address
        output var logic                       req_wr_o,     // Request is a write
        output var logic [MEM_LINE_W-1:0]      req_wr_data_o,// Data to write

        input wire logic                       res_valid_i,  // Valid response
        input wire logic [MEM_LINE_ADDR_W-1:0] res_addr_i,   // Addres of the response
        input wire logic [MEM_LINE_W-1:0]      res_data_i    // Data in from memory
    );


    instr_t instr_dec_ex, instr_ex_wb, instr_ex_mul_wb;
    instr_t [NUM_COMPLETION_PORTS-1:0] completion_queues; // Completion ports

    logic rob_wr_completed, branch_val, rob_full, sb_valid;
    logic [5:0] rob_wb_rd;
    logic [RV32-1:0] rob_wb_rd_data;
    logic [TRANS_ID_BITS-1:0] trans_id_rob_dec, sb_trans_id;
    exception_t rob_exception;

    logic [RV32-1:0] instruction_fetch_decode;
    logic [MEM_LINE_ADDR_W-1:0] instruction_pc_fetch_decode, branch_target;
    logic instruction_val_fetch_decode, flush;

    //internal signals for memory request and response
    mem_req_t  i_mem_req, d_mem_req, d_mem_pen, i_mem_pen;
    mem_res_t  i_mem_res, d_mem_res;

    fetch #() fetch_stage
    (
      .clk_i             (clk_i                       ),
      .rst_ni            (rst_ni                      ),

      .branch_target_i   (branch_target               ), // if its a JAL the target is already encoded
      .branch_valid_i    (branch_val                  ), // 1 if branch or JAL

      .exception_i       (rob_exception               ),
      .rob_full_i        (rob_full                    ),
      .flush_o           (flush                       ),

      .instruction_o     (instruction_fetch_decode    ),    // intruction form the Icache
      .instruction_pc_o  (instruction_pc_fetch_decode ),
      .instruction_val_o (instruction_val_fetch_decode),

      .mem_req_valid_o   (i_mem_req.valid             ),
      .mem_req_addr_o    (i_mem_req.addr              ),
      .mem_req_wr_o      (i_mem_req.wr                ),
      .mem_req_wr_data_o (i_mem_req.data              ),

      .mem_res_valid_i   (i_mem_res.valid             ),
      .mem_res_addr_i    (i_mem_res.addr              ),
      .mem_res_data_i    (i_mem_res.data              )
    );

    decode #() decode_stage
    (
      .clk_i                (clk_i),
      .rst_ni               (rst_ni),
      .fetch_instruction_i  (instruction_fetch_decode),
      .fetch_pc_i           (instruction_pc_fetch_decode),
      .fetch_pc_valid_i     (instruction_val_fetch_decode),
      .wr_rd_valid_i        (rob_wr_completed),
      .wr_rd_i              (rob_wb_rd),
      .wr_rd_data_i         (rob_wb_rd_data),
      .flush_i              (flush),
      .trans_id_i           (trans_id_rob_dec),
      .rob_full_i           (rob_full),

      .dec_instr_o(instr_dec_ex)
    );

    execute #() execute_stage (
      .clk_i        (clk_i),
      .rst_ni       (rst_ni),
      .dec_instr_i  (instr_dec_ex),
      .flush_i      (flush),
      .instr_o      (instr_ex_wb),
      .instr_mul_o  (instr_ex_mul_wb)
    );

    memory #() memory_stage (
        .clk_i (clk_i),
        .rst_ni(rst_ni),

        .valid_i(),
        .word_access_i(),
        .addr_i(),

        .wr_en_i(),
        .wr_data_i(),

        .rd_valid_o(),
        .rd_data_o(),

        .mem_req_valid_o   (d_mem_req.valid),
        .mem_req_addr_o    (d_mem_req.addr ),
        .mem_req_wr_o      (d_mem_req.wr   ),
        .mem_req_wr_data_o (d_mem_req.data ),

        .mem_res_valid_i   (d_mem_res.valid),
        .mem_res_addr_i    (d_mem_res.addr ),
        .mem_res_data_i    (d_mem_res.data )
    );

    always_comb begin: mem_req_logic
        if (res_addr_i == i_mem_pen.addr) begin
            i_mem_res.valid = res_valid_i;
            i_mem_res.addr  = res_addr_i;
            i_mem_res.data  = res_data_i;
        end else if (res_addr_i == d_mem_pen.addr) begin
            d_mem_res.valid = res_valid_i;
            d_mem_res.addr  = res_addr_i;
            d_mem_res.data  = res_data_i;
        end else begin
            i_mem_res.valid = '0;
            i_mem_res.addr  = '0;
            i_mem_res.data  = '0;
            d_mem_res.valid = '0;
            d_mem_res.addr  = '0;
            d_mem_res.data  = '0;
        end

        unique case ({i_mem_req.valid, d_mem_req.valid})
            2'b10: begin // Only i_mem_req valid
                req_valid_o   = i_mem_req.valid;
                req_addr_o    = i_mem_req.addr;
                req_wr_o      = i_mem_req.wr;
                req_wr_data_o = i_mem_req.data;
            end

            2'b01: begin // Only d_mem_req valid
                req_valid_o   = d_mem_req.valid;
                req_addr_o    = d_mem_req.addr;
                req_wr_o      = d_mem_req.wr;
                req_wr_data_o = d_mem_req.data;
            end

            2'b11: begin // Both valid (priority to d_mem_req)
                req_valid_o   = d_mem_req.valid;
                req_addr_o    = d_mem_req.addr;
                req_wr_o      = d_mem_req.wr;
                req_wr_data_o = d_mem_req.data;
            end

            default: begin // Neither valid
                req_valid_o   = '0;
                req_addr_o    = '0;
                req_wr_o      = '0;
                req_wr_data_o = '0;
            end
        endcase
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            i_mem_pen <= '{default: 0};
            d_mem_pen <= '{default: 0};
        end else begin
            if (i_mem_req.valid) i_mem_pen <= i_mem_req;
            if (res_addr_i == i_mem_pen.addr && i_mem_pen.valid) i_mem_pen <= '{default: 0};
            if (d_mem_req.valid) d_mem_pen <= d_mem_req;
            if (res_addr_i == d_mem_pen.addr && d_mem_pen.valid) d_mem_pen <= '{default: 0};
        end
    end

    assign completion_queues[GIQ] = instr_ex_wb;
    assign completion_queues[MIQ] = '{op: ADD,
                                      fu: NOP,
                                      ex: '{default: '0},
                                      default: 'b0
                                     };
    assign completion_queues[SIQ] = instr_ex_mul_wb;

    rob rob_i (
      .clk_i,
      .rst_ni,

      .instruction_i   (instr_dec_ex),
      .iq_i            (completion_queues),

      .trans_id_o      (trans_id_rob_dec),
      .full_o          (rob_full),

      .sb_valid_o      (sb_valid),
      .sb_trans_id_o   (sb_trans_id),

      .wr_rd_valid_o   (rob_wr_completed),
      .wr_rd_o         (rob_wb_rd),
      .wr_rd_data_o    (rob_wb_rd_data),

      .branch_valid_o  (branch_val),
      .branch_target_o (branch_target),

      .exception_o     (rob_exception)
    );



endmodule
