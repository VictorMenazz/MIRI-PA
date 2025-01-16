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

    instr_t instr_dec_ex, instr_ex_wb, instr_ex_mul_wb;
    instr_t ex_snoop, ex_mul_snoop;
    instr_t [NUM_COMPLETION_PORTS-1:0] completion_queues; // Completion ports
    instr_t [NUM_COMPLETION_PORTS-1:0] snoop_stages;

    logic rob_wr_completed, branch_val, rob_full, sb_valid, rob_stall;
    logic [5:0] rob_wb_rd;
    logic [RV32-1:0] rob_wb_rd_data;
    logic [TRANS_ID_BITS-1:0] trans_id_rob_dec, sb_trans_id;
    exception_t rob_exception;

    logic [RV32-1:0] instruction_fetch_decode;
    logic [MEM_LINE_ADDR_W-1:0] instruction_pc_fetch_decode, branch_target;
    logic instruction_val_fetch_decode, flush;

    logic                       csr_write0_valid, csr_write1_valid, csr_write2_valid, csr_write3_valid;
    logic [CSR_ADDR_W-1:0]      csr_write0_addr, csr_write1_addr, csr_write2_addr, csr_write3_addr;
    logic [REG_W-1:0]           csr_write0_data, csr_write1_data, csr_write2_data, csr_write3_data;

    logic                       satp_mode;
    logic [SATP_PPN_W-1:0]      satp_ppn;

    //internal signals for memory request and response
    mem_req_t  i_mem_req, d_mem_req;
    mem_res_t  i_mem_res, d_mem_res;

    fetch #() fetch_stage
    (
      .clk_i             (clk_i                       ),
      .rst_ni            (rst_ni                      ),

      .branch_target_i   (branch_target               ), // if its a JAL the target is already encoded
      .branch_valid_i    (branch_val                  ), // 1 if branch or JAL

      .exception_i       (rob_exception               ),
      .rob_full_i        (rob_full || rob_stall       ),
      .flush_o           (flush                       ),

      .instruction_o     (instruction_fetch_decode    ), // intruction from the Icache
      .instruction_pc_o  (instruction_pc_fetch_decode ),
      .instruction_val_o (instruction_val_fetch_decode),

      .mem_req_valid_o   (i_mem_req.valid             ),
      .mem_req_addr_o    (i_mem_req.addr              ),
      .mem_req_wr_o      (i_mem_req.wr                ),
      .mem_req_wr_data_o (i_mem_req.data              ),

      .mem_res_valid_i   (i_mem_res.valid             ),
      .mem_res_addr_i    (i_mem_res.addr              ),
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

      .flush_i              (flush),
      .completion_queues_i  (completion_queues),
      .snoop_stages_i       (snoop_stages),

      .dec_instr_o          (instr_dec_ex),
      .sb_valid_o           (sb_valid),
      .sb_trans_id_o        (sb_trans_id),
      .branch_valid_o       (branch_val),
      .branch_target_o      (branch_target),
      .rob_full_o           (rob_full),
      .rob_stall_o          (rob_stall),
      .exception_o          (rob_exception),

      /* ROB CONNECTIONS and for csrrw */
      .csr_write0_valid_i   (csr_write0_valid            ),
      .csr_write0_addr_i    (csr_write0_addr             ),
      .csr_write0_data_i    (csr_write0_data             ),

      .csr_write1_valid_i   (csr_write1_valid            ),
      .csr_write1_addr_i    (csr_write1_addr             ),
      .csr_write1_data_i    (csr_write1_data             ),

      .csr_write2_valid_i   (csr_write2_valid            ),
      .csr_write2_addr_i    (csr_write2_addr             ),
      .csr_write2_data_i    (csr_write2_data             ),

      .csr_write3_valid_i   (csr_write3_valid            ),
      .csr_write3_addr_i    (csr_write3_addr             ),
      .csr_write3_data_i    (csr_write3_data             ),
      /*csrrw*/
      .csr_read0_valid_i    (),
      .csr_read0_addr_i     (),
      .csr_read0_data_o     (),

      .satp_mode_o          (satp_mode                   ),
      .satp_ppn_o           (satp_ppn                    )
    );

    execute #() execute_stage (
      .clk_i              (clk_i       ),
      .rst_ni             (rst_ni      ),

      .dec_instr_i        (instr_dec_ex),
      .flush_i            (flush),
      .instr_snoop_o      (ex_snoop),
      .instr_mul_snoop_o  (ex_mul_snoop),
      .instr_o            (instr_ex_wb),
      .instr_mul_o        (instr_ex_mul_wb)
    );

    memory #() memory_stage (
        .clk_i             (clk_i          ),
        .rst_ni            (rst_ni         ),

        .valid_i           (),
        .word_access_i     (),
        .addr_i            (),

        .wr_op_i           (),
        .wr_data_i         (),

        .rd_valid_o        (),
        .rd_data_o         (),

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

        unique case ({i_mem_req.valid, d_mem_req.valid})
            2'b10: begin // Only i_mem_req valid
                req_valid_o   = i_mem_req.valid;
                req_i_cache_o = 1'b1;
                req_addr_o    = i_mem_req.addr;
                req_wr_o      = i_mem_req.wr;
                req_wr_data_o = i_mem_req.data;
            end

            2'b01: begin // Only d_mem_req valid
                req_valid_o   = d_mem_req.valid;
                req_i_cache_o = 1'b0;
                req_addr_o    = d_mem_req.addr;
                req_wr_o      = d_mem_req.wr;
                req_wr_data_o = d_mem_req.data;
            end

            2'b11: begin // Both valid (priority to d_mem_req)
                req_valid_o   = d_mem_req.valid;
                req_i_cache_o = 1'b0;
                req_addr_o    = d_mem_req.addr;
                req_wr_o      = d_mem_req.wr;
                req_wr_data_o = d_mem_req.data;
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
    assign completion_queues[MIQ] = '{op: ADD,
                                      fu: NOP,
                                      ex: '{default: '0},
                                      default: 'b0
                                     };
    assign completion_queues[SIQ] = instr_ex_mul_wb;

    assign snoop_stages[GIQ] = ex_snoop;
    assign snoop_stages[MIQ] = '{op: ADD,
                                      fu: NOP,
                                      ex: '{default: '0},
                                      default: 'b0
                                     };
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

endmodule
