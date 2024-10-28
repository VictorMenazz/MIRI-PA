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


    localparam logic [31:0] INSTR_ADDR_MISALIGNED = 0;
    localparam logic [31:0] INSTR_ACCESS_FAULT    = 1;
    localparam logic [31:0] ILLEGAL_INSTR         = 2;
    localparam logic [31:0] BREAKPOINT            = 3;
    localparam logic [31:0] LD_ADDR_MISALIGNED    = 4;
    localparam logic [31:0] LD_ACCESS_FAULT       = 5;
    localparam logic [31:0] ST_ADDR_MISALIGNED    = 6;
    localparam logic [31:0] ST_ACCESS_FAULT       = 7;
    localparam logic [31:0] ENV_CALL_UMODE        = 8;  // environment call from user mode
    localparam logic [31:0] ENV_CALL_SMODE        = 9;  // environment call from supervisor mode
    localparam logic [31:0] ENV_CALL_MMODE        = 11; // environment call from machine mode
    localparam logic [31:0] INSTR_PAGE_FAULT      = 12; // Instruction page fault
    localparam logic [31:0] LOAD_PAGE_FAULT       = 13; // Load page fault
    localparam logic [31:0] STORE_PAGE_FAULT      = 15; // Store page fault

    localparam int unsigned IRQ_S_SOFT  = 1;
    localparam int unsigned IRQ_M_SOFT  = 3;
    localparam int unsigned IRQ_S_TIMER = 5;
    localparam int unsigned IRQ_M_TIMER = 7;
    localparam int unsigned IRQ_S_EXT   = 9;
    localparam int unsigned IRQ_M_EXT   = 11;

    localparam logic [31:0] MIP_SSIP = (1 << IRQ_S_SOFT);
    localparam logic [31:0] MIP_MSIP = (1 << IRQ_M_SOFT);
    localparam logic [31:0] MIP_STIP = (1 << IRQ_S_TIMER);
    localparam logic [31:0] MIP_MTIP = (1 << IRQ_M_TIMER);
    localparam logic [31:0] MIP_SEIP = (1 << IRQ_S_EXT);
    localparam logic [31:0] MIP_MEIP = (1 << IRQ_M_EXT);

    localparam logic [31:0] S_SW_INTERRUPT    = (1 << 31) | IRQ_S_SOFT;
    localparam logic [31:0] M_SW_INTERRUPT    = (1 << 31) | IRQ_M_SOFT;
    localparam logic [31:0] S_TIMER_INTERRUPT = (1 << 31) | IRQ_S_TIMER;
    localparam logic [31:0] M_TIMER_INTERRUPT = (1 << 31) | IRQ_M_TIMER;
    localparam logic [31:0] S_EXT_INTERRUPT   = (1 << 31) | IRQ_S_EXT;
    localparam logic [31:0] M_EXT_INTERRUPT   = (1 << 31) | IRQ_M_EXT;

endpackage
