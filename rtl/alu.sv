/*------------------------------------------------------------------------------
*   Title:          ALU
*   Description:    Arithmetic/Logic Unit
*-----------------------------------------------------------------------------*/
module alu
    import astuto_pkg::*;
    #() (
        input wire instr_t          instruction_i,

        output var logic            branch_val_o,
        output var logic [RV32-1:0] target_o,
        output var logic [RV32-1:0] result_o
    );

    logic op_b_negate;
    logic z_flag;

    // extra bit on operands to allow add/substract with the same adder
    logic [RV32:0] a, b;
    logic [RV32+1:0] result;

    // OP   RD      BRANCH_TARGET
    // ADD  RS1+RS2 -
    // SUB  RS1-RS2 -
    // EQ   -       PC+RS1
    // JALR PC+"0"  RS1+IMM
    // JAL  PC+"0"  PC+IMM

    // L/S  -       RS1+IMM

    always_comb begin
        //if (instruction_i.op == EQ || instruction_i.op == JALR || instruction_i.op == JAL)
        if (instruction_i.op == JALR || instruction_i.op == JAL || instruction_i.op == AUIPC)
            a = {(32-MEM_LINE_ADDR_W)'('b0) , instruction_i.pc, 1'b1};
        else
            a = {instruction_i.rs1_data, 1'b1};

        // if sub, we negate all B
        // Also, we do the Equal substracting a and b and cheching if Z flag == 1
        // We do not care if we add 0 to PC fot the JAL
        op_b_negate = instruction_i.op == SUB | (instruction_i.op == EQ | instruction_i.op == GEU);
        if (instruction_i.op inside {ADDI, LW, LB, SW, SB, AUIPC})
            b = {instruction_i.imm, 1'b0};
        else
            b = {instruction_i.rs2_data, 1'b0} ^ {33{op_b_negate}};
    end


    // actual adder
    assign result = $unsigned(a) + $unsigned(b);
    assign z_flag = ~|result[RV32:1];
    assign result_o = instruction_i.op == SLLI ? instruction_i.rs1_data << instruction_i.imm : result[RV32:1];

    // In case of JALR set branch target to RS1, else to PC+RS1
    always_comb begin
        if (instruction_i.op == JALR || instruction_i.op inside {LOAD, STORE})
            target_o = instruction_i.rs1_data[PC_W-1:0] + instruction_i.imm;
        else if (instruction_i.op == EQ || instruction_i.op == GEU)
            target_o = instruction_i.pc[PC_W-1:0] + instruction_i.imm;
        else if (instruction_i.op == JAL)
            target_o = instruction_i.pc[PC_W-1:0] + instruction_i.imm;
        else
            target_o = result[PC_W:1];

        //branch_val_o    = instruction_i.op == EQ ? instruction_i.rs1_data == instruction_i.rs2_data  : (instruction_i.op == JALR || instruction_i.op == JAL);
        if (instruction_i.op == EQ)
            branch_val_o = z_flag;
        else if (instruction_i.op == GEU)
            branch_val_o = !result[32];
        else
            branch_val_o = (instruction_i.op == JALR || instruction_i.op == JAL);

    end
endmodule
