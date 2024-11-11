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


    instr_t instr_dec_ex, instr_ex_wb;

    logic [RV32-1:0] result_ex_fetch;
    logic            branch_val_ex_fetch;
    logic            jal_val_ex_fetch;
    exception_t      ex_commit_fetch;


    fetch #() fetch_stage
    (
      .clk_i         (clk_i     ),
      .rst_ni        (rst_ni    ),
      .branch_target (),
      .branch_val    (),
      .jal_val       (),
      .ex_i          (ex_commit_fetch),
      .npc_o         (req_addr_o),
      .npc_val_o     (req_valid_o)
    );

    decode decode_stage
    (
      .clk_i                (clk_i),
      .rst_ni               (rst_ni),
      .fetch_instruction_i  (res_data_i),
      .fetch_pc_i           (res_addr_i),
      .fetch_pc_valid_i     (res_valid_i),
      .wr_rd_valid_i        (),
      .wr_rd_i              (),
      .wr_rd_data_i         (),

      .dec_instr_o(instr_dec_ex)
    );

    execute execute_stage (
      .clk_i,
      .rst_ni,
      .dec_instr_i  (instr_dec_ex),
      .instr_o      (instr_ex_wb)
    );




endmodule
