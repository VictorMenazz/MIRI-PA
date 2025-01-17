/*------------------------------------------------------------------------------
*   Title:          CSR Register File
*   Description:    Contains satp and rm registers
*-----------------------------------------------------------------------------*/

module csr_regfile
    import astuto_pkg::*;
    #() (
        input wire                        clk_i,
        input wire                        rst_ni,

        input wire logic                  write0_valid_i,
        input wire logic [CSR_ADDR_W-1:0] write0_addr_i,
        input wire logic [REG_W-1:0]      write0_data_i,

        input wire logic                  write1_valid_i,
        input wire logic [CSR_ADDR_W-1:0] write1_addr_i,
        input wire logic [REG_W-1:0]      write1_data_i,

        input wire logic                  write2_valid_i,
        input wire logic [CSR_ADDR_W-1:0] write2_addr_i,
        input wire logic [REG_W-1:0]      write2_data_i,

        input wire logic                  write3_valid_i,
        input wire logic [CSR_ADDR_W-1:0] write3_addr_i,
        input wire logic [REG_W-1:0]      write3_data_i,

        input wire logic                  read0_valid_i,
        input wire logic [CSR_ADDR_W-1:0] read0_addr_i,
        output var logic [REG_W-1:0]      read0_data_o,

        input wire logic                  completion_i,

        output var logic                  satp_mode_o,
        output var logic [SATP_PPN_W-1:0] satp_ppn_o
    );

    /* Special registers
     * - MCAUSE:
     *      --> [31] 1: Interrupt 0: Exception
     *      --> [30:0] Exception code:
     *                  0: Instruction address misaligned
     *                  2: Illegal instruction
     *                  5: Store/AMO address misaligned
     *                  11: Environment call from Machine mode
     * - MTVAL:
     *      --> [31:0] : - Faulting address (for address faults like page faults or misaligned access)
     *                   - Faulting instruction (for illegal instructions)
     * - MEPC:
     *      --> [31:0] Holds the PC
     * - SATP:
     *      --> [31] 0: supervisor mode (no translation)
     *               1: TLB enabled
     *      --> [30:22] : Address Space Identifier
     *      --> [21:0] : PPN - Physical Page Number
     * - MCycle: machine cycle counter
     * - MInstRet: Machine instructions-retired counter.
     */
    logic [REG_W-1:0] mcause_d, mcause_q;
    logic [REG_W-1:0] mtval_d, mtval_q;
    logic [REG_W-1:0] mepc_d, mepc_q;
    logic [REG_W-1:0] satp_d, satp_q;
    logic [REG_W-1:0] minstret_d, minstret_q;
    logic [REG_W-1:0] mcycle_d, mcycle_q;

    always_comb begin: write_logic
        mcause_d   = mcause_q;
        mtval_d    = mtval_q;
        mepc_d     = mepc_q;
        satp_d     = satp_q;
        mcycle_d   = mcycle_q + 1'b1;
        minstret_d = minstret_q + completion_i;

        if(write0_valid_i) begin
            unique case (write0_addr_i)
                12'(CSR_MCAUSE): mcause_d = write0_data_i;
                12'(CSR_MTVAL):  mtval_d  = write0_data_i;
                12'(CSR_MEPC):   mepc_d   = write0_data_i;
                default:         satp_d   = write0_data_i;
            endcase
        end

        if(write1_valid_i) begin
            unique case (write1_addr_i)
                12'(CSR_MCAUSE): mcause_d = write1_data_i;
                12'(CSR_MTVAL):  mtval_d  = write1_data_i;
                12'(CSR_MEPC):   mepc_d   = write1_data_i;
                default:         satp_d   = write1_data_i;
            endcase
        end

        if(write2_valid_i) begin
            unique case (write2_addr_i)
                12'(CSR_MCAUSE): mcause_d = write2_data_i;
                12'(CSR_MTVAL):  mtval_d  = write2_data_i;
                12'(CSR_MEPC):   mepc_d   = write2_data_i;
                default:         satp_d   = write2_data_i;
            endcase
        end

        if(write3_valid_i) begin
            unique case (write3_addr_i)
                12'(CSR_MCAUSE):  mcause_d   = write3_data_i;
                12'(CSR_MTVAL):   mtval_d    = write3_data_i;
                12'(CSR_MEPC):    mepc_d     = write3_data_i;
                12'(CSR_INSTRET): minstret_d = write3_data_i;
                12'(CSR_CYCLE):   mcycle_d   = write3_data_i;
                12'(CSR_SATP):    satp_d     = write3_data_i;
                default:  ;
            endcase
        end
    end

    always_comb begin: read_logic
        read0_data_o = '0;

        if(read0_valid_i) begin
            unique case (read0_addr_i)
                12'(CSR_MCAUSE):  read0_data_o = mcause_q;
                12'(CSR_MTVAL):   read0_data_o = mtval_q;
                12'(CSR_MEPC):    read0_data_o = mepc_q;
                12'(CSR_INSTRET): read0_data_o = minstret_q;
                12'(CSR_CYCLE):   read0_data_o = mcycle_q;
                12'(CSR_SATP):    read0_data_o = satp_q;
                default:          read0_data_o = 0;
            endcase
        end
    end

    assign satp_mode_o = satp_q[SATP_MODE];
    assign satp_ppn_o  = satp_q[SATP_PPN_W-1:0];

    always_ff @(posedge clk_i or negedge rst_ni) begin : proc_ffs
	    if (~rst_ni) begin
	        mcause_q   <= '0;
            mtval_q    <= '0;
            mepc_q     <= '0;
            mcycle_q   <= '0;
            minstret_q <= '0;
            satp_q     <= 32'h80008000; //PUT '0 when OS implemented
	    end else begin
            mcause_q   <= mcause_d;
            mtval_q    <= mtval_d;
            mepc_q     <= mepc_d;
            mcycle_q   <= mcycle_d;
            satp_q     <= satp_d;
            minstret_q <= minstret_d;
        end
    end

endmodule
