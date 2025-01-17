/*------------------------------------------------------------------------------
*   Title:          core_pkg
*   Description:    Core package
*-----------------------------------------------------------------------------*/

package astuto_pkg;

    parameter int unsigned RV32 = 32;
    parameter int unsigned INITIAL_PC = 32'h01000;
    parameter int unsigned EXCEPTION_PC = 32'h02000;
    parameter int unsigned PC_W = 16;
    parameter int unsigned VADDR_W = 32;
    parameter int unsigned PADDR_W = 20;
    parameter int unsigned GL_ENTRIES = 8;
    parameter int unsigned TRANS_ID_BITS = $clog2(GL_ENTRIES);
    parameter int unsigned NUM_COMPLETION_PORTS = 3;
    parameter int unsigned PAGE_SIZE = 4096; // 4KB
    parameter int unsigned PAGE_SIZE_W = $clog2(PAGE_SIZE);

    /* Main Memory */
    parameter int unsigned BYTE = 8;
    parameter int unsigned MEM_SIZE = 524288 * 4; // 65 KBYTES
    parameter int unsigned MEM_LINE_W = 128; //bits
    parameter int unsigned MEM_SIZE_LINES = MEM_SIZE / (MEM_LINE_W/BYTE);
    parameter int unsigned MEM_SIZE_LINES_W = $clog2(MEM_SIZE_LINES);
    parameter int unsigned MEM_OUT_LAT = 5;
    parameter int unsigned MEM_IN_LAT = 5;
    parameter int unsigned MEM_LINE_BYTES = MEM_LINE_W/8; //bytes
    parameter int unsigned OFFSET_W = $clog2(MEM_LINE_BYTES);
    parameter int unsigned MEM_LINE_ADDR_W = PADDR_W - OFFSET_W;

    typedef struct packed {
        logic                       valid;
        logic [MEM_LINE_ADDR_W-1:0] addr;
        logic                       wr;
        logic [MEM_LINE_W-1:0]      data;
    } mem_req_t;

    typedef struct packed {
        logic                       valid;
        logic [MEM_LINE_ADDR_W-1:0] addr;
        logic [MEM_LINE_W-1:0]      data;
    } mem_res_t;

    /* REGFILE */
    parameter int unsigned NUM_REGS = 32;
    parameter int unsigned NUM_REGS_W = $clog2(NUM_REGS);
    parameter int unsigned REG_W = RV32;

    /* CSR REGFILE */
    // CSR addresses for RV32 (Standard)
    parameter int unsigned CSR_ADDR_W  = 12;
    parameter int unsigned CSR_CYCLE   = 'hc00;
    parameter int unsigned CSR_INSTRET = 'hc02;
    parameter int unsigned CSR_MCAUSE  = 'h342;
    parameter int unsigned CSR_MTVAL   = 'h343;
    parameter int unsigned CSR_MEPC    = 'h341;
    parameter int unsigned CSR_SATP    = 'h180;
    parameter int unsigned SATP_MODE   = 31;
    parameter int unsigned SATP_PPN_W  = 22;

    typedef enum logic[1:0] {
      PRIV_LVL_M = 2'b11,
      PRIV_LVL_S = 2'b01,
      PRIV_LVL_U = 2'b00
    } priv_lvl_t;

    /* CACHE */
    parameter int unsigned NUM_WAYS = 1;
    parameter int unsigned CACHE_LINES = 4;
    parameter int unsigned CACHE_LINE_W = MEM_LINE_W;
    parameter int unsigned CACHE_LINE_BYTES = MEM_LINE_BYTES;
    parameter int unsigned INDEX_W = $clog2(CACHE_LINES);
    parameter int unsigned WAYS_W = $clog2(NUM_WAYS);
    parameter int unsigned TAG_W = PADDR_W - INDEX_W - OFFSET_W;

    /* TLB */
    parameter int unsigned TLB_SETS  = 4;  // Number of sets
    parameter int unsigned TLB_WAYS  = 1;  // Associativity
    parameter int unsigned TLB_TAG_W = 20; // VPN size
    parameter int unsigned TLB_PPN_W = 8;  // PPN size

    /* STORE BUFFER */
    typedef struct packed {
        logic               valid;
        logic [PADDR_W-1:0] addr;
        logic [REG_W-1:0]   data;
        logic               size;
    } sb_entry_t;

    parameter int unsigned MAIN_SB_ENTRIES   = 4;
    parameter int unsigned MAIN_SB_ENTRIES_W = $clog2(MAIN_SB_ENTRIES);

    // pillados de arianne, podemos definir solo los que usaremos o dejar estos
    typedef enum logic [6:0] { // basic ALU op
                                ADD, SUB, ADDW, SUBW, ADDI, AUIPC,
                                // logic operations
                                XORL, ORL, ANDL,
                                // shifts
                                SRA, SRL, SLL, SRLW, SLLW, SRAW, SLLI,
                                // comparisons
                                LTS, LTU, GES, GEU, EQ, NE,
                                // jumps
                                JALR, JAL,
                                // set lower than operations
                                SLTS, SLTU,
                                // CSR functions
                                MRET, SRET, DRET, ECALL, WFI, FENCE, FENCE_I, SFENCE_VMA, CSR_WRITE, CSR_READ, CSR_SET, CSR_CLEAR,
                                // LSU functions
                                LD, SD, LW, LWU, SW, LH, LHU, SH, LB, SB, LBU,
                                // Atomic Memory Operations
                                AMO_LRW, AMO_LRD, AMO_SCW, AMO_SCD,
                                AMO_SWAPW, AMO_ADDW, AMO_ANDW, AMO_ORW, AMO_XORW, AMO_MAXW, AMO_MAXWU, AMO_MINW, AMO_MINWU,
                                AMO_SWAPD, AMO_ADDD, AMO_ANDD, AMO_ORD, AMO_XORD, AMO_MAXD, AMO_MAXDU, AMO_MIND, AMO_MINDU,
                                // Multiplications
                                MUL, MULH, MULHU, MULHSU, MULW,
                                // Divisions
                                DIV, DIVU, DIVW, DIVUW, REM, REMU, REMW, REMUW,
                                // Floating-Point Load and Store Instructions
                                FLD, FLW, FLH, FLB, FSD, FSW, FSH, FSB,
                                // Floating-Point Computational Instructions
                                FADD, FSUB, FMUL, FDIV, FMIN_MAX, FSQRT, FMADD, FMSUB, FNMSUB, FNMADD,
                                // Floating-Point Conversion and Move Instructions
                                FCVT_F2I, FCVT_I2F, FCVT_F2F, FSGNJ, FMV_F2X, FMV_X2F,
                                // Floating-Point Compare Instructions
                                FCMP,
                                // Floating-Point Classify Instruction
                                FCLASS,
                                // Vectorial Floating-Point Instructions that don't directly map onto the scalar ones
                                VFMIN, VFMAX, VFSGNJ, VFSGNJN, VFSGNJX, VFEQ, VFNE, VFLT, VFGE, VFLE, VFGT, VFCPKAB_S, VFCPKCD_S, VFCPKAB_D, VFCPKCD_D
                           } op_t;


    typedef enum logic[3:0] { // pillado de arianne, podemos canviarlo como queramos (a mi el none no me gusta)
        NOP,       // 0
        LOAD,      // 1
        STORE,     // 2
        ALU,       // 3
        CTRL_FLOW, // 4
        MULT,      // 5
        CSR        // 6
    } fu_t;

    typedef struct packed {
         logic [RV32-1:0] cause; // cause of exception
         logic [RV32-1:0] tval;  // additional information of causing exception (e.g.: instruction causing it),
                             // address of LD/ST fault
         logic        valid;
    } exception_t;

    typedef enum {
        GIQ,    // General Issue (ALU)  0
        SIQ,    // Special Issue (MULT) 1
        MIQ     // Memory  Issue        2
    } completion_ports;

    typedef struct packed {
        logic [RV32-1:0] pc;
        logic [TRANS_ID_BITS-1:0]   trans_id;
        fu_t                        fu;
        op_t                        op;
        logic [4:0]                 rs1;
        logic [REG_W-1:0]           rs1_data;
        logic                       rs1_val;
        logic [4:0]                 rs2;
        logic [REG_W-1:0]           rs2_data;
        logic                       rs2_val;
        logic [4:0]                 rd;
        logic [REG_W-1:0]           rd_data;
        logic                       rd_val;
        logic                       branch_val;
        logic [31:0]                target;
        logic [31:0]                prediction_pc;
        logic                       prediction;
        logic [31:0]                imm;
        logic                       valid;
        logic                       completed;
        exception_t                 ex;
    } instr_t;

endpackage
