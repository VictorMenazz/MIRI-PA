/*------------------------------------------------------------------------------
*   Title:          Multiply pipeline
*   Description:    5-cycle multiplication
*-----------------------------------------------------------------------------*/

module mult
    import astuto_pkg::*;
    #() (
        input wire logic            clk_i,
        input wire logic            rst_ni,
        input var instr_t           instr_i,
        input wire logic            flush_i,

        output var [RV32-1:0]       result_o,
        output var                  result_val_o
    );


    logic [RV32-1:0] result_m1, result_m2, result_m3, result_m4;
    logic valid_m1, valid_m2, valid_m3, valid_m4;


    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni || flush_i) begin
            result_m1 <= 0;
            result_m2 <= 0;
            result_m3 <= 0;
            result_m4 <= 0;
            valid_m1 <= 0;
            valid_m2 <= 0;
            valid_m3 <= 0;
            valid_m4 <= 0;
            result_o <= 0;
            result_val_o <= 0;
        end else begin
            if (instr_i.fu == MULT && instr_i.op == MUL) begin
               result_m1 <= instr_i.rs1_data * instr_i.rs2_data;
               valid_m1  <= 'b1;
            end else begin
               result_m1 <= 'b0;
               valid_m1  <= 'b0;
            end
            result_m2 <= result_m1;
            result_m3 <= result_m2;
            result_m4 <= result_m3;
            valid_m2  <= valid_m1;
            valid_m3  <= valid_m2;
            valid_m4  <= valid_m3;
            result_o  <= result_m4;
            result_val_o <= valid_m4;
        end
    end
endmodule
