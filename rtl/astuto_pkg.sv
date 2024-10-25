/*------------------------------------------------------------------------------
*   Title:          core_pkg
*   Description:    Core package
*-----------------------------------------------------------------------------*/

package astuto_pkg;

    parameter int unsigned RV32 = 32;
    parameter int unsigned INITIAL_PC = 32'h01000;
    parameter int unsigned EXCEPTION_PC = 32'h02000;
    parameter int unsigned PC_W = RV32;
    parameter int unsigned VADDR_W = 32;
    parameter int unsigned PADDR_W = 20;

    /* Main Memory */
    parameter int unsigned BYTE = 8;
    parameter int unsigned MEM_SIZE = 4096 * 4; // 16 KBYTES
    parameter int unsigned MEM_OUT_LAT = 5;
    parameter int unsigned MEM_IN_LAT = 5;

    /* REGFILE */
    parameter int unsigned NUM_REGS = 32;
    parameter int unsigned NUM_REGS_W = $clog2(NUM_REGS);
    parameter int unsigned REG_W = RV32;

    /* DECODE */
    typedef struct packed {
        logic [PC_W-1:0] pc;
        // OPCODE etc
    } decoded_instr_t;

    /* CACHE */
    parameter int unsigned NUM_WAYS = 1;
    parameter int unsigned CACHE_LINES = 4;
    parameter int unsigned CACHE_LINE_W = 128;
    parameter int unsigned OFFSET_W = 0; //todo
    parameter int unsigned WAYS_W = $clog2(NUM_WAYS);
    parameter int unsigned TAG_W = 0; //todo

    typedef struct packed  {
        logic                    valid;
        logic                    dirty;
        logic [TAG_W-1:0]        tag;
        logic [CACHE_LINE_W-1:0] data;
    } cache_line_t;

endpackage
