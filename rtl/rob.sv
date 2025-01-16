/*------------------------------------------------------------------------------
*   Title:          Reorder Buffer
*   Description:    Allows out of order execution
*-----------------------------------------------------------------------------*/



module rob
    import astuto_pkg::*;
    #() (
        input wire          clk_i,
        input wire          rst_ni,

        input wire instr_t                              instruction_i,
        input wire instr_t [NUM_COMPLETION_PORTS-1:0]   iq_i,          // Completion ports
        input wire instr_t [NUM_COMPLETION_PORTS-1:0]   snoop_stages_i,// Info from stages
        input wire logic                                flush_i,

        output var logic [TRANS_ID_BITS-1:0]            trans_id_o,
        output var logic                                full_o,

        output var logic                                sb_valid_o,    // store buffer can commit the store
        output var logic [TRANS_ID_BITS-1:0]            sb_trans_id_o, // id of the store to send

        output var logic                                completion_o,
        output var logic                                wr_rd_valid_o,
        output var logic [NUM_REGS_W-1:0]               wr_rd_o,
        output var logic [REG_W-1:0]                    wr_rd_data_o,

        // Bypasses
        output var logic [REG_W-1:0]                    bypass_rd_data_o,
        output var logic [1:0]                          bypass_rsx_valid_o, // [0] is rs1, [1] rs2

        // branches and exceptions
        output var logic                                branch_valid_o,
        output var logic [MEM_LINE_ADDR_W-1:0]          target_o,
        output var logic                                stall_o,

        output var logic                                write0_valid_o,
        output var logic [CSR_ADDR_W-1:0]               write0_addr_o,
        output var logic [REG_W-1:0]                    write0_data_o,

        output var logic                                write1_valid_o,
        output var logic [CSR_ADDR_W-1:0]               write1_addr_o,
        output var logic [REG_W-1:0]                    write1_data_o,

        output var logic                                write2_valid_o,
        output var logic [CSR_ADDR_W-1:0]               write2_addr_o,
        output var logic [REG_W-1:0]                    write2_data_o,

        output var logic                                write3_valid_o,
        output var logic [CSR_ADDR_W-1:0]               write3_addr_o,
        output var logic [REG_W-1:0]                    write3_data_o,

        output var logic                                read0_valid_o,
        output var logic [CSR_ADDR_W-1:0]               read0_addr_o,
        input wire logic [REG_W-1:0]                    read0_data_i,

        output var logic                                flush_o,
        output var exception_t                          exception_o
    );

    instr_t [GL_ENTRIES-1:0] rob_q, rob_d;
    instr_t rob_head;
    logic [TRANS_ID_BITS-1:0] head_q, head_d, tail_q, tail_d, min_index, min_dist, bypass_trans;
    logic [TRANS_ID_BITS-1:0] min_index_snp, min_dist_snp, bypass_trans_snp;
    logic [TRANS_ID_BITS-1:0] normalized [2:0];
    logic [TRANS_ID_BITS-1:0] normalized_snp [2:0];
    logic empty, bypass_valid, bypass_head, bypass_valid_snp;

    // read on head (oldest); write on tail (youngest)
    assign full_o = (tail_q + 1) % GL_ENTRIES == head_q;
    assign empty  = tail_q == head_q;

    assign trans_id_o = tail_q; // if full_o is true, that trans_id is invalid

    assign rob_head = rob_q[head_q];

    always_comb begin: commit
        wr_rd_valid_o       = 0;
        wr_rd_o             = 0;
        wr_rd_data_o        = 0;
        completion_o        = 0;

        exception_o         = 0;
        branch_valid_o      = 0;
        target_o            = 0;
        // Store Buffer
        // we have to check on
        sb_valid_o          = 0;
        sb_trans_id_o       = 0;

        write0_valid_o = 0;
        write0_addr_o  = 0;
        write0_data_o  = 0;
        write1_valid_o = 0;
        write1_addr_o  = 0;
        write1_data_o  = 0;
        write2_valid_o = 0;
        write2_addr_o  = 0;
        write2_data_o  = 0;
        write3_valid_o = 0;
        write3_addr_o  = 0;
        write3_data_o  = 0;
        read0_valid_o  = 0;
        read0_addr_o   = 0;
        flush_o        = 0;

        // commit senior
        if (rob_head.completed) begin

            completion_o        = 1;

            wr_rd_valid_o       = ~rob_head.ex.valid ? rob_head.rd_val : 0;
            wr_rd_o             = rob_head.rd;
            wr_rd_data_o        = rob_head.rd_data;
            // Store Buffer
            // we have to check on the SB if that store has an exception
            sb_valid_o          = rob_head.fu == STORE;
            sb_trans_id_o       = rob_head.trans_id;

            exception_o         = rob_head.ex;
            branch_valid_o      = rob_head.fu == CTRL_FLOW && rob_head.valid;
            target_o            = rob_head.target;

            // Update MCAUSE
            if (rob_head.ex.valid) begin
                write0_valid_o = 1;
                write0_addr_o  = CSR_MCAUSE;
                write0_data_o  = rob_head.ex.cause;
                write1_valid_o = 1;
                write1_addr_o  = CSR_MTVAL;
                write1_data_o  = rob_head.ex.tval;
                write2_valid_o = 1;
                write2_addr_o  = CSR_MEPC;
                write2_data_o  = rob_head.pc;
            end
            if (rob_head.op == CSR_WRITE || rob_head.op == CSR_SET) begin
                write3_valid_o = rob_head.rs1_val;
                write3_addr_o  = rob_head.imm[12:0];
                write3_data_o  = rob_head.rs1_data;
                read0_valid_o  = rob_head.rd;
                read0_addr_o   = rob_head.imm[12:0];
                if (rob_head.op == CSR_WRITE)
                    wr_rd_data_o   = read0_data_i;
                else
                    wr_rd_data_o   = read0_data_i | rob_head.rs1_data;

                if (rob_head.imm[12:0] == CSR_SATP & write3_valid_o)
                    flush_o=1;
            end
            if (rob_head.op == SRET) begin
                write3_valid_o = 1;
                write3_addr_o  = CSR_SATP;
                read0_valid_o  = 1;
                read0_addr_o   = CSR_SATP;
                flush_o        = 1;
                write3_data_o  = {1'b0,read0_data_i[30:0]};
            end
        end
    end

    always_comb begin // push and pop in rob
        tail_d = tail_q;
        head_d = head_q;
        rob_d  = rob_q;

        // commit senior
        if (rob_head.completed) begin
            head_d              = (head_q + 1) % GL_ENTRIES;
            rob_d[head_q] = '{op: ADD, fu: NOP, ex: '{default: '0}, default: 'b0};
        end

        // new entry
        if (instruction_i.valid && ~full_o) begin // we can push even if stalled
            rob_d[tail_q] = instruction_i;
            tail_d = (tail_q + 1) % GL_ENTRIES;
        end

        // ALU_wb port TODO possible 2 cycle from _ff on ALU and here
        if (iq_i[GIQ].completed) begin
            rob_d[iq_i[GIQ].trans_id] = iq_i[GIQ];
        end

        // Mult port TODO possible 2 cycle from _ff on ALU and here
        if (iq_i[SIQ].completed) begin
            rob_d[iq_i[SIQ].trans_id].completed = 1'b1;
            rob_d[iq_i[SIQ].trans_id].rd_data   = iq_i[SIQ].rd_data;
        end

        // Mem port
        if (iq_i[MIQ].completed) begin
            rob_d[iq_i[MIQ].trans_id] = iq_i[MIQ];
        end

    end // push and pop

    always_comb begin: depencencies
        stall_o = 0;
        for (int i = 0; i < GL_ENTRIES; i++) begin
            if ((i >= head_q && i < GL_ENTRIES) || (i < tail_q && head_q > tail_q)) begin
                // if we need a result for a new instruction
                if (((instruction_i.rs1 == rob_q[i].rd && instruction_i.rs1_val)       // we need rd for rs1 or rs2
                        || (instruction_i.rs2 == rob_q[i].rd && instruction_i.rs2_val)
                    )
                    && bypass_rsx_valid_o == 0                                         // we dont have a bypass
                    && rob_q[i].valid                                                  // the entry is valid
                    && i != instruction_i.trans_id                                     // we are not checking ourselves
                    //&& ~iq_i[min_index].completed
                    && instruction_i.valid                                             // the intruction comming is valid
                ) begin
                    stall_o = 1'b1;
                end
            end
        end
    end

    always_comb begin: bypass
        min_dist         = -1;
        min_dist_snp     = -1;
        min_index        = 0;
        min_index_snp    = 0;
        normalized       = '{default: '0};
        normalized_snp   = '{default: '0};
        bypass_trans     = 0;
        bypass_trans_snp = 0;
        bypass_rd_data_o    = '0;
        bypass_rsx_valid_o  = '0;

    // Commit bypass
        // 1st check if we need to bypass from the thing we are doing writeback
        bypass_head  = (rob_head.valid && rob_head.trans_id != instruction_i.trans_id
                        && rob_head.completed && instruction_i.valid);

        if ((instruction_i.rs1 == rob_head.rd && instruction_i.rs1_val) && bypass_head) begin
            bypass_rd_data_o      = rob_head.rd_data;
            bypass_rsx_valid_o[0] = 1'b1;
        end
        if ((instruction_i.rs2 == rob_head.rd && instruction_i.rs2_val) && bypass_head) begin
            bypass_rd_data_o      = rob_head.rd_data;
            bypass_rsx_valid_o[1] = 1'b1;
        end

    // Completion bypasses
        // 2nd check if we need to bypass from completion ports
        for (int i = 0; i < 3; i++) begin
            // Normalize position relative to head
            if (iq_i[i].valid && iq_i[i].completed) begin
                if (iq_i[i].trans_id >= head_q) begin
                    normalized[i] = iq_i[i].trans_id - head_q;
                end else begin
                    normalized[i] = iq_i[i].trans_id + GL_ENTRIES - head_q;
                end
                if (rob_q[iq_i[i].trans_id].valid && normalized[i] < min_dist) begin
                    min_dist = normalized[i];
                    min_index = i;
                end
            end
        end
        bypass_trans = iq_i[min_index].trans_id;
        bypass_valid = (rob_q[bypass_trans].valid && bypass_trans != instruction_i.trans_id
                        && iq_i[min_index].completed && instruction_i.valid);

        if ((instruction_i.rs1 == rob_q[bypass_trans].rd && instruction_i.rs1_val) && bypass_valid) begin
            bypass_rd_data_o      = iq_i[min_index].rd_data;
            bypass_rsx_valid_o[0] = 1'b1;
        end
        if ((instruction_i.rs2 == rob_q[bypass_trans].rd && instruction_i.rs2_val) && bypass_valid) begin
            bypass_rd_data_o      = iq_i[min_index].rd_data;
            bypass_rsx_valid_o[1] = 1'b1;
        end

    // Snoop bypasses
        // 3rd check if we need to bypass directly from the stage
        for (int i = 0; i < 3; i++) begin
            // Normalize position relative to head
            if (snoop_stages_i[i].valid && snoop_stages_i[i].completed) begin
                if (snoop_stages_i[i].trans_id >= head_q) begin
                    normalized_snp[i] = snoop_stages_i[i].trans_id - head_q;
                end else begin
                    normalized_snp[i] = snoop_stages_i[i].trans_id + GL_ENTRIES - head_q;
                end
                if (rob_q[snoop_stages_i[i].trans_id].valid && normalized_snp[i] < min_dist) begin
                    min_dist_snp = normalized_snp[i];
                    min_index_snp = i;
                end
            end
        end
        bypass_trans_snp = snoop_stages_i[min_index].trans_id;
        bypass_valid_snp = (rob_q[bypass_trans_snp].valid && bypass_trans_snp != instruction_i.trans_id
                        && snoop_stages_i[min_index].completed && instruction_i.valid);

        if ((instruction_i.rs1 == rob_q[bypass_trans_snp].rd && instruction_i.rs1_val) && bypass_valid_snp) begin
            bypass_rd_data_o      = snoop_stages_i[min_index].rd_data;
            bypass_rsx_valid_o[0] = 1'b1;
        end
        if ((instruction_i.rs2 == rob_q[bypass_trans_snp].rd && instruction_i.rs2_val) && bypass_valid_snp) begin
            bypass_rd_data_o      = snoop_stages_i[min_index].rd_data;
            bypass_rsx_valid_o[1] = 1'b1;
        end
    end // bypasses


    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            rob_q <= '{default : 'b0};
            tail_q <= 0;
            head_q <= 0;
        end else begin
            if (flush_i | flush_o)
                rob_q <= '{default : 'b0};
            else
                rob_q  <= rob_d;

            tail_q <= tail_d;
            head_q <= head_d;
        end
    end




    endmodule
