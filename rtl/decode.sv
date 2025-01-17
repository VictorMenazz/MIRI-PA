/*------------------------------------------------------------------------------
*   Title:          Decode Stage
*   Description:    Decode the instructiio and read the source registers
*-----------------------------------------------------------------------------*/
module decode
    import astuto_pkg::*;
    #() (
        input wire                        clk_i,
        input wire                        rst_ni,

        input wire logic [RV32-1:0]       fetch_instruction_i,
        input wire logic [RV32-1:0]       fetch_pc_i,
        input wire logic [RV32-1:0]       fetch_pc_predict_i,
        input wire logic                  fetch_pc_valid_i,
        input wire logic                  fetch_predict_i,

        input wire logic                  flush_i,
        input wire instr_t [NUM_COMPLETION_PORTS-1:0]   completion_queues_i, // Completion ports
        input wire instr_t [NUM_COMPLETION_PORTS-1:0]   snoop_stages_i,
        input wire logic                  stall_i,

        output var instr_t                              dec_instr_o,
        output var logic                                sb_valid_o,    // store buffer can commit the store
        output var logic [TRANS_ID_BITS-1:0]            sb_trans_id_o, // id of the store to send
        output var logic                                branch_valid_o,
        output var logic                                branch_not_taken_o,
        output var logic                                prediction_o,
        output var logic [MEM_LINE_ADDR_W-1:0]          target_o,
        output var logic [MEM_LINE_ADDR_W-1:0]          predict_pc_o,
        output var logic [MEM_LINE_ADDR_W-1:0]          culprit_pc_o,
        output var logic                                rob_full_o,
        output var logic                                rob_stall_o,
        output var logic                                flush_o,
        output var exception_t                          exception_o,

        output var logic                  satp_mode_o,
        output var logic [SATP_PPN_W-1:0] satp_ppn_o
    );

    instr_t dec_instr,  dec_instr_d, dec_instr_stall;
    logic [REG_W-1:0] rs1, rs2;
    logic [REG_W-1:0] bypass_rd;
    logic [1:0] bypass_rsx_valid;
    logic [TRANS_ID_BITS-1:0] trans_id_rob_dec;
    logic                  rob_wr_rd_valid, rob_stall_q, completion;
    logic [NUM_REGS_W-1:0] rob_wr_rd;
    logic [REG_W-1:0]      rob_wr_rd_data;

    logic                       csr_write0_valid, csr_write1_valid, csr_write2_valid, csr_write3_valid, csr_read0_valid;
    logic [CSR_ADDR_W-1:0]      csr_write0_addr, csr_write1_addr, csr_write2_addr, csr_write3_addr, csr_read0_addr;
    logic [REG_W-1:0]           csr_write0_data, csr_write1_data, csr_write2_data, csr_write3_data, csr_read0_data;


    //TODO: csrrw, sret instructions
    //TODO: supervisor bit input to know if illegal instructions
    decoder decoder_i
    (
      .fetch_instruction_i  (fetch_instruction_i),
      .fetch_pc_i           (fetch_pc_i),
      .fetch_pc_predict_i   (fetch_pc_predict_i),
      .fetch_predict_i      (fetch_predict_i),
      .fetch_pc_valid_i     (fetch_pc_valid_i),
      .trans_id_i           (trans_id_rob_dec),
      .priv_i               (astuto_pkg::priv_lvl_t'({1'b0 ,satp_ppn_o})),
      .dec_instr_o          (dec_instr)
    );


    regfile #() regfile_i
    (
      .clk_i            (clk_i            ),
      .rst_ni           (rst_ni           ),

      .wr_rd_valid_i    (rob_wr_rd_valid),
      .wr_rd_i          (rob_wr_rd),
      .wr_rd_data_i     (rob_wr_rd_data),

      .rd_rs1_valid_i   (dec_instr.rs1_val),
      .rd_rs1_i         (dec_instr.rs1    ),
      .rd_rs1_data_o    (rs1              ),

      .rd_rs2_valid_i   (dec_instr.rs2_val),
      .rd_rs2_i         (dec_instr.rs2    ),
      .rd_rs2_data_o    (rs2              )
    );

    csr_regfile #() csr_regfile_i
    (
      .clk_i            (clk_i           ),
      .rst_ni           (rst_ni          ),

      .completion_i     (completion      ),

      .write0_valid_i   (csr_write0_valid),
      .write0_addr_i    (csr_write0_addr ),
      .write0_data_i    (csr_write0_data ),

      .write1_valid_i   (csr_write1_valid),
      .write1_addr_i    (csr_write1_addr ),
      .write1_data_i    (csr_write1_data ),

      .write2_valid_i   (csr_write2_valid),
      .write2_addr_i    (csr_write2_addr ),
      .write2_data_i    (csr_write2_data ),

      .write3_valid_i   (csr_write3_valid),
      .write3_addr_i    (csr_write3_addr ),
      .write3_data_i    (csr_write3_data ),

      .read0_valid_i    (csr_read0_valid ),
      .read0_addr_i     (csr_read0_addr  ),
      .read0_data_o     (csr_read0_data  ),

      .satp_mode_o      (satp_mode_o     ),
      .satp_ppn_o       (satp_ppn_o      )
    );

    rob rob_i (
      .clk_i,
      .rst_ni,

      .instruction_i      (dec_instr_d),
      .iq_i               (completion_queues_i),
      .snoop_stages_i     (snoop_stages_i),
      .flush_i            (flush_i),

      .trans_id_o         (trans_id_rob_dec),
      .full_o             (rob_full_o),
      .stall_i            (stall_i),

      .sb_valid_o         (sb_valid_o),
      .sb_trans_id_o      (sb_trans_id_o),

      .completion_o       (completion),
      .wr_rd_valid_o      (rob_wr_rd_valid),
      .wr_rd_o            (rob_wr_rd),
      .wr_rd_data_o       (rob_wr_rd_data),

      .bypass_rd_data_o   (bypass_rd),
      .bypass_rsx_valid_o (bypass_rsx_valid),

      .branch_valid_o     (branch_valid_o),
      .target_o           (target_o),
      .branch_not_taken_o (branch_not_taken_o),
      .prediction_o       (prediction_o),
      .culprit_pc_o       (culprit_pc_o),
      .predict_pc_o       (predict_pc_o),
      .stall_o            (rob_stall_o),

      .write0_valid_o   (csr_write0_valid),
      .write0_addr_o    (csr_write0_addr ),
      .write0_data_o    (csr_write0_data ),

      .write1_valid_o   (csr_write1_valid),
      .write1_addr_o    (csr_write1_addr ),
      .write1_data_o    (csr_write1_data ),

      .write2_valid_o   (csr_write2_valid),
      .write2_addr_o    (csr_write2_addr ),
      .write2_data_o    (csr_write2_data ),

      .write3_valid_o   (csr_write3_valid),
      .write3_addr_o    (csr_write3_addr ),
      .write3_data_o    (csr_write3_data ),

      .read0_valid_o    (csr_read0_valid),
      .read0_addr_o     (csr_read0_addr ),
      .read0_data_i     (csr_read0_data ),

      .flush_o            (flush_o),
      .exception_o        (exception_o)
    );


    assign dec_instr_d = (dec_instr_stall.valid) ? dec_instr_stall : dec_instr;
    /*always_comb begin
        dec_instr_d = dec_instr;
        if (stall_i) begin
            dec_instr_d = dec_instr_o;
        end
    end*/


    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
	        dec_instr_o     <= '{op: ADD,
                                 fu: NOP,
                                 ex: '{default: '0},
                                 default: 'b0
                                };
            rob_stall_q     <= '0;
            dec_instr_stall <= '0;
        end
        else if (flush_i | flush_o) begin
            dec_instr_o <= '{op: ADD,
                             fu: NOP,
                             ex: '{default: '0},
                             default: 'b0
                            };
        end
        else if (stall_i | rob_stall_o | rob_full_o) begin
            dec_instr_o     <= '{op: ADD,
                                    fu: NOP,
                                    ex: '{default: '0},
                                    default: 'b0
                                };
            dec_instr_stall <= dec_instr_d;
        end
        else begin
            dec_instr_o           <= dec_instr_d;
            dec_instr_o.trans_id  <= trans_id_rob_dec;
            dec_instr_o.rs1_data  <= bypass_rsx_valid[0] ? bypass_rd : rob_stall_q && ~rob_stall_o ? rs1 : rs1;
            dec_instr_o.rs2_data  <= bypass_rsx_valid[1] ? bypass_rd : rob_stall_q && ~rob_stall_o ? rs2 : rs2;
            rob_stall_q           <= rob_stall_o;
            dec_instr_stall.valid <= '0;
        end
    end


endmodule
