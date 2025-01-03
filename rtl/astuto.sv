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
    logic [RV32-1:0] instruction_fetch_decode;
    logic [MEM_LINE_ADDR_W-1:0] instruction_pc_fetch_decode;
    logic instruction_val_fetch_decode;
    logic            branch_val_ex_fetch;
    logic            jal_val_ex_fetch;
    logic [MEM_LINE_ADDR_W-1:0] npc;
    logic                       npc_val, flush;


    fetch #() fetch_stage
    (
      .clk_i             (clk_i     ),
      .rst_ni            (rst_ni    ),

      .branch_target_i   (instr_ex_wb.branch_target), // if its a JAL the target is already encoded
      .branch_valid_i    (instr_ex_wb.branch_val),    // 1 if branch or JAL

      .exception_i       (instr_ex_wb.ex),
      .flush_o           (flush),

      .instruction_o     (instruction_fetch_decode),    // intruction form the Icache
      .instruction_pc_o  (instruction_pc_fetch_decode),
      .instruction_val_o (instruction_val_fetch_decode),

      .mem_req_valid_o   (req_valid_o),
      .mem_req_addr_o    (req_addr_o),

      .mem_req_wr_o      (req_wr_o),
      .mem_req_wr_data_o (req_wr_data_o),

      .mem_res_valid_i   (res_valid_i),
      .mem_res_addr_i    (res_addr_i),
      .mem_res_data_i    (res_data_i)
    );

    decode decode_stage
    (
      .clk_i                (clk_i),
      .rst_ni               (rst_ni),
      .fetch_instruction_i  (instruction_fetch_decode),
      .fetch_pc_i           (instruction_pc_fetch_decode),
      .fetch_pc_valid_i     (instruction_val_fetch_decode),
      .wr_rd_valid_i        (instr_ex_wb.completed),
      .wr_rd_i              (instr_ex_wb.rd),
      .wr_rd_data_i         (instr_ex_wb.rd_data),
      .flush_i              (flush),

      .dec_instr_o(instr_dec_ex)
    );

    execute execute_stage (
      .clk_i,
      .rst_ni,
      .dec_instr_i  (instr_dec_ex),
      .flush_i      (flush),
      .instr_o      (instr_ex_wb)
    );




endmodule
