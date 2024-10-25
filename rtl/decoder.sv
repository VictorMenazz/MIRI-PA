/*------------------------------------------------------------------------------
*   Title:          Decode Stage
*   Description:    Decode the instruction to split the different parameters
*-----------------------------------------------------------------------------*/

module decoder
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,

        input wire logic [PC_W-1:0] fetch_instruction_i

    );

endmodule