/*------------------------------------------------------------------------------
*   Title:          Decode Stage
*   Description:    Decode the instruction to split the different parameters
*-----------------------------------------------------------------------------*/

module decoder
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,
        input wire logic [PC_W-1:0] fetch_instruction_i,
        input wire logic [PC_W-1:0] fetch_pc_i,

        output var instr_t          dec_instr_o
    );

    instr_t dec_instr;
    riscv::instruction_t instr;
    logic illegal_instr;

    // conversion to riscv types for easy access to the diferent fields
    assign instr = riscv::instruction_t'(fetch_instruction_i);

    always_comb begin
        dec_instr.pc        = fetch_pc_i;
        dec_instr.trans_id  = '0;
        dec_instr.fu        = NONE;
        dec_instr.op        = ADD;
        dec_instr.rs1       = '0;
        dec_instr.rs2       = '0;
        dec_instr.rd        = '0;
        dec_instr.imm       = '0;
        dec_instr.ex        = '{default: '0};
        illegal_instr       = 0;



        unique case (instr.rtype.opcode)
            riscv::Alu: begin
                dec_instr.fu  = (instr.rtype.funct7 == 7'b000_0001) ? MULT : ALU;
                dec_instr.rs1 = instr.rtype.rs1;
                dec_instr.rs2 = instr.rtype.rs2;
                dec_instr.rd  = instr.rtype.rd;

                unique case ({instr.rtype.funct7, instr.rtype.funct3})
                    {7'b000_0000, 3'b000}: dec_instr.op = ADD;
                    {7'b010_0000, 3'b000}: dec_instr.op = SUB;
                    {7'b000_0001, 3'b000}: dec_instr.op = MUL;
                    default: begin
                        illegal_instr = 1'b1;
                    end
                endcase
            end
            riscv::AluImm: begin
                dec_instr.fu  = ALU;
                dec_instr.rs1[4:0]  = instr.itype.rs1;
                dec_instr.rd [4:0]  = instr.itype.rd;
                dec_instr.op        = ADD;  // Always an add, because we only have this instruction in this OP code, and out NOP is also and ADDI
                if (|instr.itype.funct3)    // We only allow ADDI, so any other funct3 is illegal
                    illegal_instr = 1'b1;
            end
            riscv::Load: begin
                dec_instr.fu  = LOAD;
                dec_instr.rs1[4:0] = instr.itype.rs1;
                dec_instr.rd[4:0]  = instr.itype.rd;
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

                case (instr.stype.funct3)
                    3'b000: dec_instr.op = EQ;
                    default: illegal_instr = 1'b1;
                endcase
            end
            // Jump and link register
            riscv::Jalr: begin
                dec_instr.fu        = CTRL_FLOW;
                dec_instr.op        = JALR;
                dec_instr.rs1[4:0]  = instr.itype.rs1;
                dec_instr.rd[4:0]   = instr.itype.rd;
                // invalid jump and link register -> reserved for vector encoding
                if (instr.itype.funct3 != 3'b0) illegal_instr = 1'b1;
            end
            default: illegal_instr = 1'b1;
        endcase

        if (illegal_instr) begin
            dec_instr.ex.cause = riscv::ILLEGAL_INSTR;
            dec_instr.ex.valid = 1'b1;
        end
    end


    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
	        dec_instr_o.pc        <= fetch_pc_i;
	        dec_instr_o.trans_id  <= '0;
	        dec_instr_o.fu        <= NONE;
	        dec_instr_o.op        <= ADD;
	        dec_instr_o.rs1       <= '0;
	        dec_instr_o.rs2       <= '0;
	        dec_instr_o.rd        <= '0;
	        dec_instr_o.imm       <= '0;
	        dec_instr_o.ex        <= '{default: '0};
        end else begin
            dec_instr_o <= dec_instr;
        end
    end

endmodule

