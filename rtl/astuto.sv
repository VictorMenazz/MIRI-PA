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


    logic                       wr_rm_valid, fetch_wr_rm_valid, mem_st_wr_rm_valid;
    logic [1:0]                 wr_rm, fetch_wr_rm, mem_st_wr_rm;
    logic [REG_W-1:0]           wr_rm_data, fetch_wr_rm_data, mem_st_wr_rm_data;
    logic                       rd_rm_valid, fetch_rd_rm_valid, mem_st_rd_rm_valid;
    logic [1:0]                 rd_rm, fetch_rd_rm, mem_st_rd_rm;
    logic [REG_W-1:0]           rd_rm_data, fetch_rd_rm_data, mem_st_rd_rm_data;

    /*SHOULD WE DELETE THESE PORTS?*/
    logic                       wr_satp_valid, fetch_wr_satp_valid, mem_st_wr_satp_valid;
    logic [REG_W-1:0]           wr_satp_data, fetch_wr_satp_data, mem_st_wr_satp_data;

    logic [RV32-1:0]            satp;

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

      .wr_rm_valid_o     (fetch_wr_rm_valid           ),
      .wr_rm_o           (fetch_wr_rm                 ),
      .wr_rm_data_o      (fetch_wr_rm_data            ),

      .rd_rm_valid_o     (fetch_rd_rm_valid           ),
      .rd_rm_o           (fetch_rd_rm                 ),
      .rd_rm_data_i      (fetch_rd_rm_data            ),

      .wr_satp_valid_o   (fetch_wr_satp_valid         ),
      .wr_satp_data_o    (fetch_wr_satp_data          ),

      .satp_i            (satp                        )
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

      .wr_rm_valid_i        (wr_rm_valid                 ),
      .wr_rm_i              (wr_rm                       ),
      .wr_rm_data_i         (wr_rm_data                  ),

      .rd_rm_valid_i        (rd_rm_valid                 ),
      .rd_rm_i              (rd_rm                       ),
      .rd_rm_data_o         (rd_rm_data                  ),

      .wr_satp_valid_i      (wr_satp_valid               ),
      .wr_satp_data_i       (wr_satp_data                ),

      .satp_o               (satp                        )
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

        .valid_i(),
        .word_access_i(),
        .addr_i(),

        .wr_op_i(),
        .wr_data_i(),

        .rd_valid_o(),
        .rd_data_o(),

        .mem_req_valid_o   (d_mem_req.valid),
        .mem_req_addr_o    (d_mem_req.addr ),
        .mem_req_wr_o      (d_mem_req.wr   ),
        .mem_req_wr_data_o (d_mem_req.data ),

        .mem_res_valid_i   (d_mem_res.valid),
        .mem_res_addr_i    (d_mem_res.addr ),
        .mem_res_data_i    (d_mem_res.data ),

        .satp_i            (satp           )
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

    always_comb begin: wr_rm_ports_logic
        wr_rm_valid = '0;
        wr_rm       = '0;
        wr_rm_data  = '0;

        if(fetch_wr_rm_valid) begin
            wr_rm_valid = fetch_wr_rm_valid;
            wr_rm       = fetch_wr_rm;
            wr_rm_data  = fetch_wr_rm_data;
        end
    end

    always_comb begin: rd_rm_ports_logic
        rd_rm_valid = '0;
        rd_rm       = '0;

        if(fetch_rd_rm_valid) begin
            rd_rm_valid = fetch_rd_rm_valid;
            rd_rm       = fetch_rd_rm;
        end
    end

    always_comb begin: wr_satp_ports_logic
        wr_satp_valid = '0;
        wr_satp_data  = '0;

        if(wr_satp_valid) begin
            wr_satp_valid = fetch_wr_satp_valid;
            wr_satp_data  = fetch_wr_satp_data;
        end
    end

endmodule
