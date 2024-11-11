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


    fetch #() fetch_stage
    (
      .clk_i  (clk_i     ),
      .rst_ni (rst_ni    ),
      .fetch_instruction_i,
      .npc_o  (fetch_pc_o)
    );

    decoder decode_stage
    (
      .clk_i,
      .rst_ni,
      .fetch_instruction_i, //temporal until fetch is finished
      .fetch_pc_i(fetch_pc_o),
      .dec_instr_o(instr_dec_ex)
    );

    execute execute_stage (
      .clk_i,
      .rst_ni,
      .dec_instr_i(instr_dec_ex),
      .result_o()
    );




endmodule
