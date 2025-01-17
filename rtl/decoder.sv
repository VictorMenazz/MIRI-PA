/*------------------------------------------------------------------------------
*   Title:          Decoder
*   Description:    Decodes the instruction to split the different parameters
*-----------------------------------------------------------------------------*/

module decoder
    import astuto_pkg::*;
    #() (
        input wire logic [RV32-1:0] fetch_instruction_i,
        input wire logic [RV32-1:0] fetch_pc_i,
        input wire logic            fetch_pc_valid_i,
        input wire logic [RV32-1:0] fetch_pc_predict_i,
        input wire logic            fetch_predict_i,
        input var  priv_lvl_t       priv_i,
        input wire logic [TRANS_ID_BITS-1:0] trans_id_i,

        output var instr_t          dec_instr_o
    );

    instr_t dec_instr;
    riscv::instruction_t instr;
    logic illegal_instr;

    // conversion to riscv types for easy access to the diferent fields
    assign instr = riscv::instruction_t'(fetch_instruction_i);

    always_comb begin
	    dec_instr = '{pc: fetch_pc_i,
                      prediction: fetch_predict_i,
                      prediction_pc: fetch_pc_predict_i,
                      op: ADD,
                      fu: NOP,
                      trans_id: trans_id_i,
                      ex: '{default: '0},
                      default: 'b0
                     };
        illegal_instr       = 0;



        unique case (instr.rtype.opcode)
            riscv::Alu: begin

                dec_instr.fu      = (instr.rtype.funct7 == 7'b000_0001) ? MULT : ALU;
                dec_instr.rs1     = instr.rtype.rs1;
                dec_instr.rs2     = instr.rtype.rs2;
                dec_instr.rd      = instr.rtype.rd;
                dec_instr.rs1_val = 1'b1;
                dec_instr.rs2_val = 1'b1;
                dec_instr.rd_val  = 1'b1;
                dec_instr.valid     = 1'b1;

                unique case ({instr.rtype.funct7, instr.rtype.funct3})
                    {7'b000_0000, 3'b000}: dec_instr.op = ADD;
                    {7'b000_0000, 3'b001}: dec_instr.op = SLL;
                    {7'b010_0000, 3'b000}: dec_instr.op = SUB;
                    {7'b000_0001, 3'b000}: dec_instr.op = MUL;
                    default: begin
                        illegal_instr = 1'b1;
                    end
                endcase
            end
            riscv::Lui: begin
                dec_instr.fu      = ALU;
                dec_instr.rd      = instr.utype.rd;
                dec_instr.rd_val  = 1'b1;
                dec_instr.valid     = 1'b1;
                dec_instr.imm       = {fetch_instruction_i[31:12],12'(0)};
                dec_instr.op        = ADDI;  // Always an add, because we only have this instruction in this OP code, and out NOP is also and ADDI
            end
            riscv::Auipc: begin
                dec_instr.fu      = ALU;
                dec_instr.rd      = instr.utype.rd;
                dec_instr.rd_val  = 1'b1;
                dec_instr.valid     = 1'b1;
                dec_instr.imm       = {fetch_instruction_i[31:12],12'(0)};
                dec_instr.op        = AUIPC;  // Always an add, because we only have this instruction in this OP code, and out NOP is also and ADDI
            end
            riscv::AluImm: begin
                dec_instr.fu  = ALU;
                dec_instr.rs1[4:0]  = instr.itype.rs1;
                dec_instr.rd [4:0]  = instr.itype.rd;
                dec_instr.rs1_val   = 1'b1;
                dec_instr.rd_val    = 1'b1;
                dec_instr.op        = instr.itype.funct3 == 001 ? SLLI : ADDI;  // Always an add, because we only have this instruction in this OP code, and out NOP is also and ADDI
                dec_instr.imm       = instr.itype.funct3 == 001 ? 20'(fetch_instruction_i[24:20]) : {20'(fetch_instruction_i[31]),fetch_instruction_i[31:20]};
                dec_instr.valid     = 1'b1;
                if (|instr.itype.funct3[14:13])    // We only allow ADDI and SLLI, so any other funct3 is illegal
                    illegal_instr = 1'b1;
            end
            riscv::Load: begin
                dec_instr.fu  = LOAD;
                dec_instr.rs1[4:0]  = instr.itype.rs1;
                dec_instr.rd [4:0]  = instr.itype.rd;
                dec_instr.rs1_val   = 1'b1;
                dec_instr.rd_val    = 1'b1;
                dec_instr.valid     = 1'b1;
                dec_instr.imm       = {20'(fetch_instruction_i[31]),fetch_instruction_i[31:20]};
                // determine load size and signed type
                unique case (instr.itype.funct3)
                    3'b000: dec_instr.op  = LB;
                    3'b010: dec_instr.op  = LW;
                    default: illegal_instr = 1'b1;
                endcase
            end
            riscv::Store: begin
                dec_instr.fu  = STORE;
                dec_instr.rs1[4:0]  = instr.stype.rs1;
                dec_instr.rs2[4:0]  = instr.stype.rs2;
                dec_instr.rs1_val   = 1'b1;
                dec_instr.rs2_val   = 1'b1;
                dec_instr.valid     = 1'b1;
                dec_instr.imm       = {20'(fetch_instruction_i[31]),fetch_instruction_i[31:25],fetch_instruction_i[11:7]};
                // determine store size
                unique case (instr.stype.funct3)
                    3'b000: dec_instr.op  = SB;
                    3'b010: dec_instr.op  = SW;
                    default: illegal_instr = 1'b1;
                endcase
            end
            riscv::Branch: begin
                dec_instr.fu        = CTRL_FLOW;
                dec_instr.rs1[4:0]  = instr.stype.rs1;
                dec_instr.rs2[4:0]  = instr.stype.rs2;
                dec_instr.rs1_val   = 1'b1;
                dec_instr.rs2_val   = 1'b1;
                dec_instr.valid     = 1'b1;
                dec_instr.imm       = {instr.stype.imm,instr.stype.imm0};

                case (instr.stype.funct3)
                    3'b000: dec_instr.op = EQ;
                    3'b101: dec_instr.op = GEU;
                    default: illegal_instr = 1'b1;
                endcase
            end
            // Jump and link register
            riscv::Jalr: begin
                dec_instr.fu        = CTRL_FLOW;
                dec_instr.op        = JALR;
                dec_instr.rs1[4:0]  = instr.itype.rs1;
                dec_instr.rd [4:0]  = instr.itype.rd;
                dec_instr.rs1_val   = 1'b1;
                dec_instr.rd_val    = 1'b1;
                dec_instr.imm       = {20'(fetch_instruction_i[31]),fetch_instruction_i[31:20]};
                dec_instr.valid     = 1'b1;
                // invalid jump and link register -> reserved for vector encoding
                if (instr.itype.funct3 != 3'b0) illegal_instr = 1'b1;
            end
            // Jump and link
            riscv::Jal: begin
                dec_instr.fu        = CTRL_FLOW;
                dec_instr.op        = JAL;
                dec_instr.rd[4:0]   = instr.utype.rd;
                dec_instr.rd_val    = 1'b1;
                dec_instr.imm       = {11'(fetch_instruction_i[31]),fetch_instruction_i[31],fetch_instruction_i[19:12],fetch_instruction_i[20],fetch_instruction_i[30:21], 1'b0};
                dec_instr.valid     = 1'b1;
            end
            // CSR
            riscv::System: begin
                dec_instr.fu        = CSR;
                unique case (instr.itype.funct3)
                    3'b000: begin
                        if (instr.itype.imm == 12'b1_0000_0010 && priv_i == PRIV_LVL_S)
                            dec_instr.op = SRET;
                        else
                            illegal_instr = 1;
                    end
                    3'b001: begin
                        dec_instr.op  = CSR_WRITE;
                        dec_instr.rd_val    = 1'b1;
                        dec_instr.rs1_val   = 1'b1;
                        dec_instr.rs1[4:0]  = instr.itype.rs1;
                        dec_instr.rd [4:0]  = instr.itype.rd;
                        dec_instr.imm       = {20'(0),fetch_instruction_i[31:20]};
                        if (!(fetch_instruction_i[31:20] inside {CSR_MCAUSE, CSR_MTVAL, CSR_MEPC, CSR_SATP, CSR_INSTRET, CSR_CYCLE}))
                            illegal_instr = 1;
                    end
                    3'b010: begin //CSRRS
                        dec_instr.op  = CSR_SET;
                        dec_instr.rd_val    = 1'b1;
                        dec_instr.rs1_val   = instr.itype.rs1 != 0;
                        dec_instr.rs1[4:0]  = instr.itype.rs1;
                        dec_instr.rd [4:0]  = instr.itype.rd;
                        dec_instr.imm       = {20'(0),fetch_instruction_i[31:20]};
                        if (!(fetch_instruction_i[31:20] inside {CSR_MCAUSE, CSR_MTVAL, CSR_MEPC, CSR_SATP, CSR_INSTRET, CSR_CYCLE}))
                            illegal_instr = 1;
                    end
                    default: illegal_instr = 1'b1;
                endcase
                dec_instr.valid     = 1'b1;
            end
            default: illegal_instr = fetch_instruction_i != 'b0;
        endcase

        if (illegal_instr || (!dec_instr.valid & fetch_pc_valid_i)) begin
            dec_instr.ex.cause = riscv::ILLEGAL_INSTR;
            dec_instr.ex.valid = 1'b1;
            dec_instr.valid    = 1'b0;
            dec_instr.completed = 1'b1;
            dec_instr.valid    = 1'b1;
        end
    end

    assign dec_instr_o = dec_instr;
endmodule

