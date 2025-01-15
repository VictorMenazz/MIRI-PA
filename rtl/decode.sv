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

        input wire logic                  wr_rd_valid_i,
        input wire logic [NUM_REGS_W-1:0] wr_rd_i,
        input wire logic [REG_W-1:0]      wr_rd_data_i,
        input wire logic                  flush_i,

        output var instr_t                dec_instr_o,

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

        output var logic                  satp_mode_o,
        output var logic [SATP_PPN_W-1:0] satp_ppn_o
    );

    instr_t dec_instr;
    logic [REG_W-1:0] rs1, rs2;

    //TODO: csrrw, sret instructions
    //TODO: supervisor bit input to know if illegal instructions
    decoder decode_stage
    (
      .fetch_instruction_i  (fetch_instruction_i),
      .fetch_pc_i           (fetch_pc_i),
      .dec_instr_o          (dec_instr)
    );


    regfile #() regfile_i
    (
      .clk_i            (clk_i            ),
      .rst_ni           (rst_ni           ),

      .wr_rd_valid_i    (wr_rd_valid_i    ),
      .wr_rd_i          (wr_rd_i          ),
      .wr_rd_data_i     (wr_rd_data_i     ),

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


    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni || flush_i) begin
	        dec_instr_o <= '{op: ADD,
                             fu: NOP,
                             ex: '{default: '0},
                             default: 'b0
                            };
        end else begin
	        dec_instr_o          <= dec_instr;
            dec_instr_o.rs1_data <= rs1;
            dec_instr_o.rs2_data <= rs2;
        end
    end


endmodule
