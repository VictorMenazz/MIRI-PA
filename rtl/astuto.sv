/*------------------------------------------------------------------------------
*   Title:          Astuto Core
*   Description:    Astuto Core module
*-----------------------------------------------------------------------------*/

module astuto
    import astuto_pkg::*;
    #() (
        input wire logic                       clk_i,
        input wire logic                       rst_ni,

        output var logic                       req_valid_o,   // Valid request
        output var logic                       req_i_cache_o, // 1: i_cache request, 0: data cache
        output var logic [MEM_LINE_ADDR_W-1:0] req_addr_o,    // Address
        output var logic                       req_wr_o,      // Request is a write
        output var logic [MEM_LINE_W-1:0]      req_wr_data_o, // Data to write

        input wire logic                       res_valid_i,   // Valid response
        input wire logic                       res_i_cache_i, // 1: i_cache response, 0: data cache
        input wire logic [MEM_LINE_ADDR_W-1:0] res_addr_i,    // Address of the response
        input wire logic [MEM_LINE_W-1:0]      res_data_i     // Data in from memory
    );

    instr_t instr_dec_ex, instr_ex_wb, instr_ex_mul_wb, instr_mem_wb;
    instr_t ex_snoop, ex_mul_snoop, mem_snoop;
    instr_t [NUM_COMPLETION_PORTS-1:0] completion_queues; // Completion ports
    instr_t [NUM_COMPLETION_PORTS-1:0] snoop_stages;

    logic rob_wr_completed, branch_val, rob_full, sb_valid, rob_stall, mem_stall, alu_stall;
    logic [5:0] rob_wb_rd;
    logic [RV32-1:0] rob_wb_rd_data, culprit_pc, predict_pc;
    logic [TRANS_ID_BITS-1:0] trans_id_rob_dec, sb_trans_id;
    exception_t rob_exception;

    logic [RV32-1:0] instruction_fetch_decode, target;
    logic [RV32-1:0] instruction_pc_fetch_decode, instruction_pc_prd_fetch_decode;
    logic instruction_prd_fetch_decode, instruction_val_fetch_decode, flush, rob_flush, branch_not_taken, prediction;

    logic                       satp_mode;
    logic [SATP_PPN_W-1:0]      satp_ppn;

    //internal signals for memory request and response
    mem_req_t  i_mem_req, d_mem_req;
    mem_req_t  aux_req_mem_n, aux_req_mem_r;
    mem_res_t  i_mem_res, d_mem_res;

    fetch #() fetch_stage
    (
      .clk_i             (clk_i                       ),
      .rst_ni            (rst_ni                      ),

      .target_i          (target                      ), // if its a JAL the target is already encoded
      .branch_valid_i    (branch_val                  ), // 1 if branch or JAL
      .branch_not_taken_i(branch_not_taken            ),
      .prediction_i      (prediction                  ),
      .culprit_pc_i      (culprit_pc                  ),
      .predict_pc_i      (predict_pc                  ),

      .exception_i       (rob_exception               ),
      .rob_full_i        (rob_full || rob_stall || alu_stall ),
      .flush_o           (flush                       ),

      .instruction_o     (instruction_fetch_decode    ), // intruction from the Icache
      .instruction_pc_o  (instruction_pc_fetch_decode ),
      .instruction_val_o (instruction_val_fetch_decode),
      .instruction_prd_o (instruction_prd_fetch_decode),
      .instruction_pc_prd_o (instruction_pc_prd_fetch_decode),

      .mem_req_valid_o   (i_mem_req.valid             ),
      .mem_req_addr_o    (i_mem_req.addr              ),
      .mem_req_wr_o      (i_mem_req.wr                ),
      .mem_req_wr_data_o (i_mem_req.data              ),

      .mem_res_valid_i   (i_mem_res.valid             ),
      .mem_res_addr_i    (PADDR_W'(i_mem_res.addr)    ),
      .mem_res_data_i    (i_mem_res.data              ),

      .satp_mode_i       (satp_mode                   ),
      .satp_ppn_i        (satp_ppn                    )
    );

    decode #() decode_stage
    (
      .clk_i                (clk_i),
      .rst_ni               (rst_ni),

      .fetch_instruction_i  (instruction_fetch_decode),
      .fetch_pc_i           (instruction_pc_fetch_decode),
      .fetch_pc_valid_i     (instruction_val_fetch_decode),
      .fetch_predict_i      (instruction_prd_fetch_decode),
      .fetch_pc_predict_i   (instruction_pc_prd_fetch_decode),

      .flush_i              (flush),
      .completion_queues_i  (completion_queues),
      .snoop_stages_i       (snoop_stages),
      .stall_i              (alu_stall | mem_stall),

      .dec_instr_o          (instr_dec_ex),
      .sb_valid_o           (sb_valid),
      .sb_trans_id_o        (sb_trans_id),
      .branch_valid_o       (branch_val),
      .target_o             (target),
      .branch_not_taken_o   (branch_not_taken),
      .prediction_o         (prediction),
      .culprit_pc_o         (culprit_pc),
      .predict_pc_o         (predict_pc),
      .rob_full_o           (rob_full),
      .rob_stall_o          (rob_stall),
      .flush_o              (rob_flush),
      .exception_o          (rob_exception),

      .satp_mode_o          (satp_mode                   ),
      .satp_ppn_o           (satp_ppn                    )
    );

    execute #() execute_stage (
      .clk_i              (clk_i       ),
      .rst_ni             (rst_ni      ),

      .dec_instr_i        (instr_dec_ex),
      .flush_i            (flush || rob_flush),
      .mem_stall_i        (mem_stall),

      .instr_snoop_o      (ex_snoop),
      .instr_mul_snoop_o  (ex_mul_snoop),
      .instr_o            (instr_ex_wb),
      .instr_mul_o        (instr_ex_mul_wb),
      .alu_stall_o        (alu_stall)
    );

    memory #() memory_stage (
        .clk_i             (clk_i          ),
        .rst_ni            (rst_ni         ),

        .instruction_i     (instr_ex_wb    ),
        .flush_i           (flush || rob_flush),

        .instruction_o     (instr_mem_wb   ),
        .mem_snoop_o       (mem_snoop      ),
        .mem_stall_o       (mem_stall      ),

        .mem_req_valid_o   (d_mem_req.valid),
        .mem_req_addr_o    (d_mem_req.addr ),
        .mem_req_wr_o      (d_mem_req.wr   ),
        .mem_req_wr_data_o (d_mem_req.data ),

        .mem_res_valid_i   (d_mem_res.valid),
        .mem_res_addr_i    (d_mem_res.addr ),
        .mem_res_data_i    (d_mem_res.data ),

        .satp_mode_i       (satp_mode      ),
        .satp_ppn_i        (satp_ppn       )
    );

    always_comb begin: mem_req_logic
        req_valid_o   = '0;
        req_i_cache_o = '0;
        req_addr_o    = '0;
        req_wr_o      = '0;
        req_wr_data_o = '0;
        aux_req_mem_n = '0;

        unique case ({i_mem_req.valid, d_mem_req.valid, aux_req_mem_r.valid})
            3'b100: begin // Only i_mem_req valid
                req_valid_o   = i_mem_req.valid;
                req_i_cache_o = 1'b1;
                req_addr_o    = i_mem_req.addr;
                req_wr_o      = i_mem_req.wr;
                req_wr_data_o = i_mem_req.data;
            end

            3'b010: begin // Only d_mem_req valid
                req_valid_o   = d_mem_req.valid;
                req_i_cache_o = 1'b0;
                req_addr_o    = d_mem_req.addr;
                req_wr_o      = d_mem_req.wr;
                req_wr_data_o = d_mem_req.data;
            end

            3'b110: begin // Both valid (priority to d_mem_req)
                req_valid_o         = d_mem_req.valid;
                req_i_cache_o       = 1'b0;
                req_addr_o          = d_mem_req.addr;
                req_wr_o            = d_mem_req.wr;
                req_wr_data_o       = d_mem_req.data;
                aux_req_mem_n.valid = i_mem_req.valid;
                aux_req_mem_n.addr  = i_mem_req.addr;
                aux_req_mem_n.wr    = i_mem_req.wr;
                aux_req_mem_n.data  = i_mem_req.data;
            end

            3'b001: begin // Only aux_mem_req valid
                req_valid_o   = aux_req_mem_r.valid;
                req_i_cache_o = 1'b1;
                req_addr_o    = aux_req_mem_r.addr;
                req_wr_o      = aux_req_mem_r.wr;
                req_wr_data_o = aux_req_mem_r.data;
            end

            default: begin // Neither valid
                req_valid_o   = '0;
                req_i_cache_o = '0;
                req_addr_o    = '0;
                req_wr_o      = '0;
                req_wr_data_o = '0;
            end
        endcase
    end

    assign completion_queues[GIQ] = instr_ex_wb;
    assign completion_queues[MIQ] = instr_mem_wb;
    assign completion_queues[SIQ] = instr_ex_mul_wb;

    assign snoop_stages[GIQ] = ex_snoop;
    assign snoop_stages[MIQ] = mem_snoop;
    assign snoop_stages[SIQ] = ex_mul_snoop;

    always_comb begin: mem_res_logic
        i_mem_res = '0;
        d_mem_res = '0;

        if(res_valid_i) begin
            if(res_i_cache_i) begin
                i_mem_res.valid = res_valid_i;
                i_mem_res.addr  = res_addr_i;
                i_mem_res.data  = res_data_i;
            end
            else begin
                d_mem_res.valid = res_valid_i;
                d_mem_res.addr  = res_addr_i;
                d_mem_res.data  = res_data_i;
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            aux_req_mem_r <= '0;
        end else begin
            aux_req_mem_r <= aux_req_mem_n;
        end
    end

endmodule
