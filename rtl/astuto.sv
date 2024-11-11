/*------------------------------------------------------------------------------
*   Title:          Astuto Core
*   Description:    Astuto Core module
*-----------------------------------------------------------------------------*/

module astuto
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,
        input wire logic [RV32-1:0] fetch_instruction_i,

        output var [PC_W-1:0] fetch_pc_o
    );


    instr_t instr_dec_ex;

    logic [RV32-1:0] result_ex_fetch;
    logic            branch_val_ex_fetch;
    logic            jal_val_ex_fetch;
    exception_t      ex_commit_fetch;


    fetch #() fetch_stage
    (
      .clk_i         (clk_i     ),
      .rst_ni        (rst_ni    ),
      .branch_target (result_ex_fetch),
      .branch_val    (branch_val_ex_fetch),
      .jal_val       (jal_val_ex_fetch),
      .ex_i          (ex_commit_fetch),
      .npc_o         (fetch_pc_o)
    );

    decode decode_stage
    (
      .clk_i,
      .rst_ni,
      .fetch_instruction_i, //temporal until fetch is finished
      .fetch_pc_i(fetch_pc_o),
      .wr_rd_valid_i(),
      .wr_rd_i(),
      .wr_rd_data_i(),

      .dec_instr_o(instr_dec_ex)
    );

    execute execute_stage (
      .clk_i,
      .rst_ni,
      .dec_instr_i  (instr_dec_ex),
      .branch_val_o (branch_val_ex_fetch),
      .result_o     (result_ex_fetch)
    );




endmodule
