/*------------------------------------------------------------------------------
*   Title:          Bypass unit
*   Description:    In charge of detecting bypasses and forwarding the data
*-----------------------------------------------------------------------------*/
module bypass_unit
    import astuto_pkg::*;
    #() (
        input wire instr_t                              instruction_i,
        input wire instr_t [NUM_COMPLETION_PORTS-1:0]   iq_i,          // Completion ports
        input wire instr_t [NUM_COMPLETION_PORTS-1:0]   snoop_stages_i,// Info from stages

        input wire instr_t [GL_ENTRIES-1:0]             rob_i,
        input wire logic [TRANS_ID_BITS-1:0]            head_i,

        output var logic [REG_W-1:0]                    bypass_rd_data_o,
        output var logic [1:0]                          bypass_rsx_valid_o // [0] is rs1, [1] rs2

    );


    logic [TRANS_ID_BITS-1:0] min_index, min_dist, bypass_trans;
    logic [TRANS_ID_BITS-1:0] min_index_snp, min_dist_snp, bypass_trans_snp;
    logic [TRANS_ID_BITS-1:0] min_index_rob, min_dist_rob, bypass_trans_rob;
    logic [TRANS_ID_BITS-1:0] min_index_cmp, min_dist_cmp, bypass_trans_cmp;
    logic [TRANS_ID_BITS-1:0] normalized [2:0];
    logic [TRANS_ID_BITS-1:0] normalized_snp [2:0];
    logic [TRANS_ID_BITS-1:0] normalized_cmp [2:0];
    logic [TRANS_ID_BITS-1:0] normalized_rob [2:0];
    logic bypass_head, bypass_valid_snp, bypass_valid_rob, bypass_valid_cmp;
    instr_t rob_head;

    assign rob_head = rob_i[head_i];

    always_comb begin: bypass
        min_dist         = -1;
        min_dist_snp     = -1;
        min_dist_rob     = -1;
        min_dist_cmp     = -1;
        min_index        = 0;
        min_index_snp    = 0;
        min_index_rob    = 0;
        min_index_cmp    = 0;
        normalized       = '{default: '0};
        normalized_snp   = '{default: '0};
        normalized_rob   = '{default: '0};
        normalized_cmp   = '{default: '0};
        bypass_trans     = 0;
        bypass_trans_snp = 0;
        bypass_trans_snp = 0;
        bypass_trans_cmp = 0;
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

    // Rob bypasses
        // 2nd check if we have the data on a younger completed instruction
        for (int i = 0; i < GL_ENTRIES; i++) begin
            // Normalize position relative to head
            if (rob_i[i].valid && rob_i[i].completed) begin
                if (rob_i[i].trans_id >= head_i) begin
                    normalized_rob[i] = rob_i[i].trans_id - head_i;
                end else begin
                    normalized_rob[i] = rob_i[i].trans_id + GL_ENTRIES - head_i;
                end
                if (normalized_rob[i] < min_dist_rob) begin
                    min_dist_rob  = normalized_rob[i];
                    min_index_rob = i;
                end
            end
        end
        bypass_trans_rob = rob_i[min_index_rob].trans_id;
        bypass_valid_rob = (rob_i[bypass_trans_rob].valid && bypass_trans_rob != instruction_i.trans_id
                          && rob_i[min_index_rob].completed && instruction_i.valid);

        if ((instruction_i.rs1 == rob_i[bypass_trans_rob].rd && instruction_i.rs1_val) && bypass_valid_rob) begin
            bypass_rd_data_o      = rob_i[min_index_rob].rd_data;
            bypass_rsx_valid_o[0] = 1'b1;
        end
        if ((instruction_i.rs2 == rob_i[bypass_trans_rob].rd && instruction_i.rs2_val) && bypass_valid_rob) begin
            bypass_rd_data_o      = rob_i[min_index_rob].rd_data;
            bypass_rsx_valid_o[1] = 1'b1;
        end

    // Completion bypasses
        // 3rd check if we need to bypass from completion ports
        for (int i = 0; i < 3; i++) begin
            // Normalize position relative to head
            if (iq_i[i].valid && iq_i[i].completed) begin
                if (iq_i[i].trans_id >= head_i) begin
                    normalized_cmp[i] = iq_i[i].trans_id - head_i;
                end else begin
                    normalized_cmp[i] = iq_i[i].trans_id + GL_ENTRIES - head_i;
                end
                if (rob_i[iq_i[i].trans_id].valid && normalized_cmp[i] < min_dist_cmp) begin
                    min_dist_cmp = normalized_cmp[i];
                    min_index_cmp = i;
                end
            end
        end
        bypass_trans_cmp = iq_i[min_index_cmp].trans_id;
        bypass_valid_cmp = (rob_i[bypass_trans_cmp].valid && bypass_trans_cmp != instruction_i.trans_id
                        && iq_i[min_index_cmp].completed && instruction_i.valid);

        if ((instruction_i.rs1 == rob_i[bypass_trans_cmp].rd && instruction_i.rs1_val) && bypass_valid_cmp) begin
            bypass_rd_data_o      = iq_i[min_index_cmp].rd_data;
            bypass_rsx_valid_o[0] = 1'b1;
        end
        if ((instruction_i.rs2 == rob_i[bypass_trans_cmp].rd && instruction_i.rs2_val) && bypass_valid_cmp) begin
            bypass_rd_data_o      = iq_i[min_index_cmp].rd_data;
            bypass_rsx_valid_o[1] = 1'b1;
        end

    // Snoop bypasses
        // 4th check if we need to bypass directly from the stage
        for (int i = 0; i < 3; i++) begin
            // Normalize position relative to head
            if (snoop_stages_i[i].valid && snoop_stages_i[i].completed) begin
                if (snoop_stages_i[i].trans_id >= head_i) begin
                    normalized_snp[i] = snoop_stages_i[i].trans_id - head_i;
                end else begin
                    normalized_snp[i] = snoop_stages_i[i].trans_id + GL_ENTRIES - head_i;
                end
                if (rob_i[snoop_stages_i[i].trans_id].valid && normalized_snp[i] < min_dist) begin
                    min_dist_snp = normalized_snp[i];
                    min_index_snp = i;
                end
            end
        end
        bypass_trans_snp = snoop_stages_i[min_index].trans_id;
        bypass_valid_snp = (rob_i[bypass_trans_snp].valid && bypass_trans_snp != instruction_i.trans_id
                        && snoop_stages_i[min_index].completed && instruction_i.valid);

        if ((instruction_i.rs1 == rob_i[bypass_trans_snp].rd && instruction_i.rs1_val) && bypass_valid_snp) begin
            bypass_rd_data_o      = snoop_stages_i[min_index].rd_data;
            bypass_rsx_valid_o[0] = 1'b1;
        end
        if ((instruction_i.rs2 == rob_i[bypass_trans_snp].rd && instruction_i.rs2_val) && bypass_valid_snp) begin
            bypass_rd_data_o      = snoop_stages_i[min_index].rd_data;
            bypass_rsx_valid_o[1] = 1'b1;
        end
    end // bypasses


endmodule
