/*------------------------------------------------------------------------------
*   Title:          ALU
*   Description:    Arithmetic/Logic Unit
*-----------------------------------------------------------------------------*/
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

    // OP   RD       RS1  RS2
    // ADD  RS1+RS2   -    -
    // SUB  RS1-RS2   -    -
    // EQ   PC + RS1  -    -
    // JAL  RS1       PC

    always_comb begin
    // prepare operand a
        if (instruction_i.op == EQ)
            a = {instruction_i.pc, 1'b1};
        else
            a = {instruction_i.rs1_data, 1'b1};

    // prepare operand b; if sub, we negate all B
    // Also, we do the Equal substracting a and b and cheching if Z flag == 1
        op_b_negate = instruction_i.op == SUB | instruction_i.op == EQ;
        b = {instruction_i.rs2_data, 1'b0} ^ {33{op_b_negate}};

    end


    // actual adder
    assign result = $unsigned(a) + $unsigned(b);
    assign z_flag = ~|result[RV32:1];
    assign result_o = result[RV32:1];
    assign branch_val_o = instruction_i.op == EQ ? z_flag : 1'b0;
endmodule
