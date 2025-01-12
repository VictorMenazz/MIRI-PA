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

        input wire logic                  wr_rm_valid_i,
        input wire logic [1:0]            wr_rm_i,
        input wire logic [REG_W-1:0]      wr_rm_data_i,

        input wire logic                  rd_rm_valid_i,
        input wire logic [1:0]            rd_rm_i,
        output var logic [REG_W-1:0]      rd_rm_data_o,

        input wire logic                  wr_satp_valid_i,
        input wire logic [REG_W-1:0]      wr_satp_data_i,

        output var logic [RV32-1:0]       satp_o
    );

    instr_t dec_instr;
    logic [REG_W-1:0] rs1, rs2;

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
      .clk_i            (clk_i            ),
      .rst_ni           (rst_ni           ),

      .wr_rm_valid_i    (wr_rm_valid_i    ),
      .wr_rm_i          (wr_rm_i          ),
      .wr_rm_data_i     (wr_rm_data_i     ),

      .rd_rm_valid_i    (rd_rm_valid_i    ),
      .rd_rm_i          (rd_rm_i          ),
      .rd_rm_data_o     (rd_rm_data_o     ),

      .wr_satp_valid_i  (wr_satp_valid_i  ),
      .wr_satp_data_i   (wr_satp_data_i   ),

      .rd_satp_valid_i  (1'b1             ),
      .rd_satp_data_o   (satp_o           )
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
