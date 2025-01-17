/*------------------------------------------------------------------------------
*   Title:          Branch prector
*   Description:
*-----------------------------------------------------------------------------*/


module bp
    import astuto_pkg::*;
    #() (
        input wire logic                       clk_i,
        input wire logic                       rst_ni,

        input wire logic                       branch_valid_i,
        input wire logic                       misspredict_i,
        input wire logic [RV32-1:0]            target_i,
        input wire logic [RV32-1:0]            culprit_pc_i,

        input wire logic [RV32-1:0]            pc_i,

        output var logic                       predict_val_o,
        output var logic [RV32-1:0]            predict_pc_o
    );


    logic [RV32-1:0] targets [4];
    logic [RV32-1:0] culprits [4];
    logic [1:0] head_q, id_present;
    logic present;

    always_comb begin
        predict_val_o = 0;
        predict_pc_o  = pc_i;
        present       = 0;
        id_present    = 0;

        // check if we have current pc
        for (int i = 0; i < 4; i++) begin
            if (culprits[i] == pc_i) begin
                predict_val_o = 1;
                predict_pc_o  = targets[i];
            end
        end

        // check if we have the prediciton
        for (int i = 0; i < 4; i++) begin
            if (culprits[i] == culprit_pc_i & (branch_valid_i || misspredict_i)) begin
                present = 1;
                id_present = i;
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            targets <= '{default: '0};
            culprits<= '{default: '0};
            head_q <= 0;
        end else begin
            head_q <= head_q;

            if (branch_valid_i || misspredict_i) begin // new value
                if (present) begin
                    targets [id_present] <= target_i;
                    culprits[id_present] <= culprit_pc_i;
                end else begin
                    targets [head_q] <= target_i;
                    culprits[head_q] <= culprit_pc_i;
                end
                head_q <= present ? head_q : head_q + 1;
            end
        end
    end

endmodule
