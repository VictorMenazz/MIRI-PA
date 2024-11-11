module alu
    import astuto_pkg::*;
    #() (
        input wire logic            clk_i,
        input wire logic            rst_ni,
        input wire instr_t          instruction_i,
        input wire logic            [RV32-1:0]   rs1_i,
        input wire logic            [RV32-1:0]   rs2_i,

        output var logic            branch_res_o,
        output var logic [RV32-1:0] result_o
    );

    logic op_b_negate;
    logic z_flag;

    // extra bit on operands to allow add/substract with the same adder
    logic [RV32:0] a, b;
    logic [RV32+1:0] result;

    // prepare operand a
    assign a    = {rs1_i, 1'b1};

    // prepare operand b; if sub, we negate all B
    // Also, we do the Equal substracting a and b and cheching if Z flag == 1
    assign op_b_negate = instruction_i.op == SUB | instruction_i.op == EQ;
    assign b = {rs2_i, 1'b0} ^ {33{op_b_negate}};

    // actual adder
    assign result = $unsigned(a) + $unsigned(b);
    assign z_flag = ~|result[RV32:1];


    always_comb begin

        unique case (instruction_i.op)
            ADD, SUB: result_o = result[RV32:1];
            default: result_o = '0;
        endcase

        branch_res_o = instruction_i.op == EQ ? z_flag : 1'b0;
    end
endmodule
