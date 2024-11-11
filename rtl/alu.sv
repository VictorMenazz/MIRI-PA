module alu
    import astuto_pkg::*;
    #() (
        input wire instr_t          instruction_i,

        output var logic            branch_val_o,
        output var logic [RV32-1:0] result_o
    );

    logic op_b_negate;
    logic z_flag;

    // extra bit on operands to allow add/substract with the same adder
    logic [RV32:0] a, b;
    logic [RV32+1:0] result;

    // prepare operand a
    assign a    = {instruction_i.rs1_data, 1'b1};

    // prepare operand b; if sub, we negate all B
    // Also, we do the Equal substracting a and b and cheching if Z flag == 1
    assign op_b_negate = instruction_i.op == SUB | instruction_i.op == EQ;
    assign b = {instruction_i.rs2_data, 1'b0} ^ {33{op_b_negate}};

    // actual adder
    assign result = $unsigned(a) + $unsigned(b);
    assign z_flag = ~|result[RV32:1];


    always_comb begin

        unique case (instruction_i.op)
            ADD, SUB: result_o = result[RV32:1];
            default: result_o = '0;
        endcase

        branch_val_o = instruction_i.op == EQ ? z_flag : 1'b0;
    end
endmodule
