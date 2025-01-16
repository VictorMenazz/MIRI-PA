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
        input wire logic [PC_W-1:0]       fetch_pc_i,
        input wire logic                  fetch_pc_valid_i,

        input wire logic                  flush_i,
        input wire instr_t [NUM_COMPLETION_PORTS-1:0]   completion_queues_i,          // Completion ports

        input wire logic                  csr_write0_valid_i,
        input wire logic [CSR_ADDR_W-1:0] csr_write0_addr_i,
        input wire logic [REG_W-1:0]      csr_write0_data_i,

        input wire logic                  csr_write1_valid_i,
        input wire logic [CSR_ADDR_W-1:0] csr_write1_addr_i,
        input wire logic [REG_W-1:0]      csr_write1_data_i,

        input wire logic                  csr_write2_valid_i,
        input wire logic [CSR_ADDR_W-1:0] csr_write2_addr_i,
        input wire logic [REG_W-1:0]      csr_write2_data_i,

        input wire logic                  csr_write3_valid_i,
        input wire logic [CSR_ADDR_W-1:0] csr_write3_addr_i,
        input wire logic [REG_W-1:0]      csr_write3_data_i,

        input wire logic                  csr_read0_valid_i,
        input wire logic [CSR_ADDR_W-1:0] csr_read0_addr_i,
        output var logic [REG_W-1:0]      csr_read0_data_o,

        output var instr_t                              dec_instr_o,
        output var logic                                sb_valid_o,    // store buffer can commit the store
        output var logic [TRANS_ID_BITS-1:0]            sb_trans_id_o, // id of the store to send
        output var logic                                branch_valid_o,
        output var logic [MEM_LINE_ADDR_W-1:0]          branch_target_o,
        output var logic                                rob_full_o,
        output var logic                                rob_stall_o,
        output var exception_t                          exception_o,

        output var logic                  satp_mode_o,
        output var logic [SATP_PPN_W-1:0] satp_ppn_o
    );

    instr_t dec_instr, dec_instr_q;
    logic [REG_W-1:0] rs1, rs2;
    logic [REG_W-1:0] bypass_rd;
    logic [1:0] bypass_rsx_valid;
    logic [TRANS_ID_BITS-1:0] trans_id_rob_dec;
    logic                  rob_wr_rd_valid, rob_stall_q;
    logic [NUM_REGS_W-1:0] rob_wr_rd;
    logic [REG_W-1:0]      rob_wr_rd_data;

    //TODO: csrrw, sret instructions
    //TODO: supervisor bit input to know if illegal instructions
    decoder decode_stage
    (
      .fetch_instruction_i  (fetch_instruction_i),
      .fetch_pc_i           (fetch_pc_i),
      .trans_id_i           (trans_id_rob_dec),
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
      .clk_i            (clk_i             ),
      .rst_ni           (rst_ni            ),

      .write0_valid_i   (csr_write0_valid_i),
      .write0_addr_i    (csr_write0_addr_i ),
      .write0_data_i    (csr_write0_data_i ),

      .write1_valid_i   (csr_write1_valid_i),
      .write1_addr_i    (csr_write1_addr_i ),
      .write1_data_i    (csr_write1_data_i ),

      .write2_valid_i   (csr_write2_valid_i),
      .write2_addr_i    (csr_write2_addr_i ),
      .write2_data_i    (csr_write2_data_i ),

      .write3_valid_i   (csr_write3_valid_i),
      .write3_addr_i    (csr_write3_addr_i ),
      .write3_data_i    (csr_write3_data_i ),

      .read0_valid_i    (csr_read0_valid_i ),
      .read0_addr_i     (csr_read0_addr_i  ),
      .read0_data_o     (csr_read0_data_o  ),

      .satp_mode_o      (satp_mode_o       ),
      .satp_ppn_o       (satp_ppn_o        )
    );

    rob rob_i (
      .clk_i,
      .rst_ni,

      .instruction_i      (dec_instr),
      .iq_i               (completion_queues_i),

      .trans_id_o         (trans_id_rob_dec),
      .full_o             (rob_full_o),

      .sb_valid_o         (sb_valid_o),
      .sb_trans_id_o      (sb_trans_id_o),

      .wr_rd_valid_o      (rob_wr_rd_valid),
      .wr_rd_o            (rob_wr_rd),
      .wr_rd_data_o       (rob_wr_rd_data),

      .bypass_rd_data_o   (bypass_rd),
      .bypass_rsx_valid_o (bypass_rsx_valid),

      .branch_valid_o     (branch_valid_o),
      .branch_target_o    (branch_target_o),
      .stall_o            (rob_stall_o),

      .exception_o        (exception_o)
    );

    always_comb begin
        dec_instr_o = dec_instr_q;
        //dec_instr_o.valid = rob_stall_q && ~rob_stall_o ? 1 : dec_instr_q.valid; // we save a cycle because we already have the decoding done
        dec_instr_o.valid = dec_instr_q.valid; // we save a cycle because we already have the decoding done
        dec_instr_o.rs1_data = rob_stall_q && ~rob_stall_o ? rs1 : bypass_rsx_valid[0] ? bypass_rd : dec_instr_q.rs1_data;
        dec_instr_o.rs2_data = rob_stall_q && ~rob_stall_o ? rs2 : bypass_rsx_valid[1] ? bypass_rd : dec_instr_q.rs2_data;
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni || flush_i) begin
	        dec_instr_q <= '{op: ADD,
                             fu: NOP,
                             ex: '{default: '0},
                             default: 'b0
                            };
            rob_stall_q <= 0;
        end else begin
            dec_instr_q          <= dec_instr;
            dec_instr_q.trans_id <= trans_id_rob_dec;
            //dec_instr_q.rs1_data <= bypass_rsx_valid[0] ? bypass_rd : rs1;
            //dec_instr_q.rs2_data <= bypass_rsx_valid[1] ? bypass_rd : rs2;
            dec_instr_q.rs1_data <= rs1;
            dec_instr_q.rs2_data <= rs2;
            if (rob_full_o || rob_stall_o) begin
                dec_instr_q.valid    <= 0;
            end
            rob_stall_q <= rob_stall_o;
        end
    end


endmodule
