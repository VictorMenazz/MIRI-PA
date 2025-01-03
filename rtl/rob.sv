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

        output var logic [TRANS_ID_BITS-1:0]            trans_id_o,
        output var logic                                full_o,

        output var logic                                sb_valid_o,    // store buffer can commit the store
        output var logic [TRANS_ID_BITS-1:0]            sb_trans_id_o, // id of the store to send

        output var logic                                wr_rd_valid_o,
        output var logic [NUM_REGS_W-1:0]               wr_rd_o,
        output var logic [REG_W-1:0]                    wr_rd_data_o,

        // branches and exceptions
        output var logic                                branch_valid_o,
        output var logic [MEM_LINE_ADDR_W-1:0]          branch_target_o,
        output var logic                                stall_o,

        output var exception_t                          exception_o
    );

    instr_t [GL_ENTRIES-1:0] rob_q, rob_d;
    instr_t rob_head;
    logic [TRANS_ID_BITS-1:0] head_q, head_d, tail_q, tail_d;
    logic empty;

    // read on head (oldes); write on tail (youngest)
    assign full_o = (tail_q + 1) % GL_ENTRIES == head_q;
    assign empty  = tail_q == head_q;

    assign trans_id_o = tail_q; // if full_o is true, that trans_id is invalid

    assign rob_head = rob_q[head_q];

    always_comb begin
        tail_d = tail_q;
        head_d = head_q;
        rob_d  = rob_q;

        wr_rd_valid_o       = ~rob_head.ex.valid ? rob_head.completed : 0;
        wr_rd_o             = rob_head.rd;
        wr_rd_data_o        = rob_head.rd_data;
        // Store Buffer
        // we have to check on the SB if that store has an exception
        sb_valid_o          = rob_head.fu == STORE;
        sb_trans_id_o       = rob_head.trans_id;

        exception_o         = rob_head.ex;
        branch_valid_o      = rob_head.fu == CTRL_FLOW;
        branch_target_o     = rob_head.branch_target;

        // new entry
        if (instruction_i.valid && ~full_o && ~stall_o) begin
            rob_d[tail_q] = instruction_i;
            tail_d = (tail_q + 1) % GL_ENTRIES;
        end

        // Commit senior
        if (rob_head.completed) begin
            head_d              = (head_q + 1) % GL_ENTRIES;
            rob_d[head_q].valid = 0;
            rob_d[head_q].completed = 0;
        end

        // ALU port TODO possible 2 cycle from _ff on ALU and here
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

    end

    always_comb begin: depencencies
        stall_o = 0;
        for (int i = 0; i < GL_ENTRIES; i++) begin
            if ((i >= head_q && i < GL_ENTRIES) || (i < tail_q && head_q > tail_q)) begin
                // if we need a result for a new instruction
                if (((instruction_i.rs1 == rob_q[i].rd && instruction_i.rs1_val)
                    || (instruction_i.rs2 == rob_q[i].rd && instruction_i.rs2_val)
                    )
                    && rob_q[i].valid
                    && i != instruction_i.trans_id
                    //&& ~rob_d[i].completed //this will be a bypass
                    && instruction_i.valid
                ) begin
                    stall_o = 1'b1;
                end
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
            rob_q <= '{default : 'b0};
            tail_q <= 0;
            head_q <= 0;
        end else begin
            tail_q <= tail_d;
            head_q <= head_d;
            rob_q  <= rob_d;
        end
    end




    endmodule
