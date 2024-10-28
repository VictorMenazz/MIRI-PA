/*------------------------------------------------------------------------------
*   Title:          riscv_pkg
*   Description:    RISC-V standard definitions
*-----------------------------------------------------------------------------*/


package riscv;
    // --------------------
    // Opcodes
    // --------------------
    localparam Load      = 7'b00_000_11;
    localparam LoadFp    = 7'b00_001_11;
    localparam Custom0   = 7'b00_010_11;
    localparam MiscMem   = 7'b00_011_11;
    localparam AluImm    = 7'b00_100_11;
    localparam Auipc     = 7'b00_101_11;
    localparam AluImm32  = 7'b00_110_11;

    localparam Store     = 7'b01_000_11;
    localparam StoreFp   = 7'b01_001_11;
    localparam Custom1   = 7'b01_010_11;
    localparam Amo       = 7'b01_011_11;
    localparam Alu       = 7'b01_100_11;
    localparam Lui       = 7'b01_101_11;
    localparam Op32      = 7'b01_110_11;

    localparam Madd      = 7'b10_000_11;
    localparam Msub      = 7'b10_001_11;
    localparam Nmsub     = 7'b10_010_11;
    localparam Nmadd     = 7'b10_011_11;
    localparam AluFp     = 7'b10_100_11;
    localparam Rsrvd1    = 7'b10_101_11;
    localparam Custom2   = 7'b10_110_11;

    localparam Branch    = 7'b11_000_11;
    localparam Jalr      = 7'b11_001_11;
    localparam Rsrvd2    = 7'b11_010_11;
    localparam Jal       = 7'b11_011_11;
    localparam System    = 7'b11_100_11;
    localparam Rsrvd3    = 7'b11_101_11;
    localparam Custom3   = 7'b11_110_11;


    // --------------------
    // Instruction Types
    // --------------------
    typedef struct packed {
        logic [31:25] funct7;
        logic [24:20] rs2;
        logic [19:15] rs1;
        logic [14:12] funct3;
        logic [11:7]  rd;
        logic [6:0]   opcode;
    } rtype_t;

    typedef struct packed {
        logic [31:20] imm;
        logic [19:15] rs1;
        logic [14:12] funct3;
        logic [11:7]  rd;
        logic [6:0]   opcode;
    } itype_t;

    typedef struct packed {
        logic [31:25] imm;
        logic [24:20] rs2;
        logic [19:15] rs1;
        logic [14:12] funct3;
        logic [11:7]  imm0;
        logic [6:0]   opcode;
    } stype_t;

    typedef struct packed {
        logic [31:12] funct3;
        logic [11:7]  rd;
        logic [6:0]   opcode;
    } utype_t;

    typedef union packed {
        logic [31:0]   instr;
        rtype_t        rtype;
        itype_t        itype;
        stype_t        stype;
        utype_t        utype;
    } instruction_t;



endpackage
