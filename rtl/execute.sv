/*------------------------------------------------------------------------------
*   Title:          Execute Stage
*   Description:    Computing all the different operations
*-----------------------------------------------------------------------------*/

module execute
    import astuto_pkg::*;
    #() (
        input wire logic            clk_i,
        input wire logic            rst_ni,
        input var  instr_t          dec_instr_i,
        input wire logic            flush_i,
        input wire logic            mem_stall_i,

        output var instr_t          instr_snoop_o,     // data computed in this cycle
        output var instr_t          instr_mul_snoop_o,

        output var instr_t          instr_o,
        output var instr_t          instr_mul_o,
        output var logic            alu_stall_o
    );

    logic [RV32-1:0] result, result_mult;
    logic [RV32-1:0] target;
    logic [TRANS_ID_BITS-1:0] trans_id_mult;
    logic branch, result_mult_val;
    instr_t stall_buffer , dec_instr;
    logic mem_stall_q;

    alu alu_i (
      .instruction_i    (dec_instr),
      .branch_val_o     (branch),
      .target_o         (target),
      .result_o         (result)
    );

    mult mult_i (
      .clk_i      (clk_i),
      .rst_ni     (rst_ni),
      .instr_i    (dec_instr_i),
      .flush_i    (flush_i),
      .result_o   (result_mult),
      .trans_id_o (trans_id_mult),
      .result_val_o (result_mult_val)
    );

    always_comb begin
        if (mem_stall_q && mem_stall_i)
            dec_instr = stall_buffer;
        else
            dec_instr = dec_instr_i;

        instr_snoop_o = dec_instr_i;
        instr_snoop_o.rd_data       = result;
        instr_snoop_o.completed     = (dec_instr_i.fu == ALU || dec_instr_i.fu == CTRL_FLOW || dec_instr_i.fu == CSR) && dec_instr_i.valid;

        instr_mul_snoop_o           = dec_instr_i;
        instr_mul_snoop_o.trans_id  = trans_id_mult;
        instr_mul_snoop_o.rd_data   = result_mult;
        instr_mul_snoop_o.completed = result_mult_val;
    end


    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni || flush_i) begin
            instr_o <= '{op: ADD,
                        fu: NOP,
                        ex: '{default: '0},
                        default: 'b0
                       };
            instr_mul_o <= '{op: ADD,
                        fu: NOP,
                        ex: '{default: '0},
                        default: 'b0
                       };
            alu_stall_o <= 0;
            stall_buffer <= '{op: ADD,
                        fu: NOP,
                        ex: '{default: '0},
                        default: 'b0
                       };
            mem_stall_q <= 0;
        end else begin
            alu_stall_o <= mem_stall_q;
            mem_stall_q <= mem_stall_i;

            // we need to stall and save the current data
            if ((mem_stall_i && !mem_stall_q && (dec_instr_i.fu == LOAD | dec_instr_i.fu == STORE))) begin
                instr_o <= dec_instr_i;
                instr_o.rd_data       <= result;
                instr_o.completed     <= 0;
                instr_o.valid         <= 0;
                alu_stall_o           <= 1;
                stall_buffer          <= dec_instr_i;
                stall_buffer.rd_data  <= result;
            end
            else if ((mem_stall_i && !mem_stall_q && (stall_buffer.fu == LOAD | stall_buffer.fu == STORE))) begin
                instr_o <= dec_instr_i;
                instr_o.rd_data       <= result;
                instr_o.completed     <= 0;
                instr_o.valid         <= 0;
                alu_stall_o           <= 1;
                stall_buffer          <= dec_instr_i;
                stall_buffer.rd_data  <= result;
            end
            // we are comming our of stall, get back the data
            else if ((mem_stall_q & !mem_stall_i)) begin
                instr_o               <= stall_buffer;
                instr_o.branch_val    <= branch;
                instr_o.target        <= target;
                instr_o.rd_data       <= result;
                instr_o.valid         <= stall_buffer.valid;
                //instr_o.valid         <= 1Y;
                instr_o.completed     <= (dec_instr_i.fu == ALU || dec_instr_i.fu == CTRL_FLOW || dec_instr_i.fu == CSR) && dec_instr_i.valid;

            end else if ((!mem_stall_i) || (mem_stall_i
                                    & (dec_instr_i.fu == ALU || dec_instr_i.fu == CTRL_FLOW || dec_instr_i.fu == CSR)
                                    & dec_instr_i.valid)
                ) begin
                instr_o <= dec_instr_i;
                instr_o.branch_val    <= branch;
                instr_o.target        <= target;
                instr_o.rd_data       <= result;
                instr_o.completed     <= (dec_instr_i.fu == ALU || dec_instr_i.fu == CTRL_FLOW || dec_instr_i.fu == CSR) && dec_instr_i.valid;
                instr_o.valid         <= dec_instr_i.valid;
            end

            instr_mul_o           <= dec_instr_i;
            instr_mul_o.trans_id  <= trans_id_mult;
            instr_mul_o.rd_data   <= result_mult;
            instr_mul_o.completed <= result_mult_val;
        end
    end
endmodule
