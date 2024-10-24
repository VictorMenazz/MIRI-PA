/*------------------------------------------------------------------------------
*   Title:          core_pkg
*   Description:    Core package
*-----------------------------------------------------------------------------*/

package astuto_pkg;

    parameter unsigned int RV32 = 32;
    parameter unsigned int INITIAL_PC = 32'h01000;
    parameter unsigned int EXCEPTION_PC = 32'h02000;
    parameter unsigned int PC_W = RV32;

    /* REGFILE */
    parameter unsigned int NUM_REGS = 32;
    parameter unsigned int NUM_REGS_W = $clog2(NUM_REGS);
    parameter unsigned int REG_W = RV32;

    /* DECODE */
    typedef struct packed {
        logic [PC_W-1:0] pc;
        // OPCODE etc
    } decode_t

endpackage
