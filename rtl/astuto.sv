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

    instr_t                     instr_dec_ex, instr_ex_wb;

    logic [RV32-1:0]            result_ex_fetch;
    logic [RV32-1:0]            instruction_fetch_decode;
    logic [MEM_LINE_ADDR_W-1:0] instruction_pc_fetch_decode;
    logic                       instruction_val_fetch_decode;
    logic                       branch_val_ex_fetch;
    logic                       jal_val_ex_fetch;
    logic [MEM_LINE_ADDR_W-1:0] npc;
    logic                       npc_val, flush;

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

      .branch_target_i   (instr_ex_wb.branch_target   ), // if its a JAL the target is already encoded
      .branch_valid_i    (instr_ex_wb.branch_val      ), // 1 if branch or JAL

      .exception_i       (instr_ex_wb.ex              ),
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

      .csr_write0_valid_o(csr_write0_valid            ),
      .csr_write0_addr_o (csr_write0_addr             ),
      .csr_write0_data_o (csr_write0_data             ),

      .csr_write1_valid_o(csr_write1_valid            ),
      .csr_write1_addr_o (csr_write1_addr             ),
      .csr_write1_data_o (csr_write1_data             ),

      .satp_mode_i       (satp_mode                   ),
      .satp_ppn_i        (satp_ppn                    )
    );

    decode #() decode_stage
    (
      .clk_i                (clk_i                       ),
      .rst_ni               (rst_ni                      ),
      .fetch_instruction_i  (instruction_fetch_decode    ),
      .fetch_pc_i           (instruction_pc_fetch_decode ),
      .fetch_pc_valid_i     (instruction_val_fetch_decode),
      .wr_rd_valid_i        (instr_ex_wb.completed       ),
      .wr_rd_i              (instr_ex_wb.rd              ),
      .wr_rd_data_i         (instr_ex_wb.rd_data         ),
      .flush_i              (flush                       ),

      .dec_instr_o          (instr_dec_ex                ),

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

      .csr_read0_valid_i    (),
      .csr_read0_addr_i     (),
      .csr_read0_data_o     (),

      .satp_mode_o          (satp_mode                   ),
      .satp_ppn_o           (satp_ppn                    )
    );

    execute #() execute_stage (
      .clk_i        (clk_i       ),
      .rst_ni       (rst_ni      ),

      .dec_instr_i  (instr_dec_ex),
      .flush_i      (flush       ),
      .instr_o      (instr_ex_wb )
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

        .csr_write2_valid_o(csr_write2_valid),
        .csr_write2_addr_o (csr_write2_addr ),
        .csr_write2_data_o (csr_write2_data ),

        .csr_write3_valid_o(csr_write3_valid),
        .csr_write3_addr_o (csr_write3_addr ),
        .csr_write3_data_o (csr_write3_data ),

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
