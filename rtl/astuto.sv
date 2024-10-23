/*------------------------------------------------------------------------------
*   Title:          Core
*   Description:    Core module
*-----------------------------------------------------------------------------*/

module astuto
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,

        output var [RV32-1:0] fetch_pc_o
    );

    npc next_pc (
      .clk_i,
      .rst_ni,
      .npc_o(fetch_pc_o)
    );

endmodule
