/*------------------------------------------------------------------------------
*   Title:          Decode Stage
*   Description:    Decode the instruction to split the different parameters
*-----------------------------------------------------------------------------*/

module decoder
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,

        input wire logic [PC_W-1:0] fetch_instruction_i
    );

    logic [6:0] op_code;
    instr_t dec_instr;

    assign op_code = fetch_instruction_i[6:0];

    always_comb begin
        dec_instr.pc        = fetch_instruction_i;
        dec_instr.trans_id  = '0;
        dec_instr.fu        = '0;
        dec_instr.op        = '0;
        dec_instr.rs1       = '0;
        dec_instr.rs2       = '0;
        dec_instr.rd        = '0;
        dec_instr.imm       = '0;
        dec_instr.ex        = '{default: '0};

        unique case (op_code)





        endcase





    end

endmodule
