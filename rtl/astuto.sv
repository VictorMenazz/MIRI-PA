/*------------------------------------------------------------------------------
*   Title:          Astuto Core
*   Description:    Astuto Core module
*-----------------------------------------------------------------------------*/

module astuto
    import astuto_pkg::*;
    #() (
        input wire clk_i,
        input wire rst_ni,

        output var [RV32-1:0] fetch_pc_o
    );

    fetch #() fetch_stage
    (
      .clk_i  (clk_i     ),
      .rst_ni (rst_ni    ),
      .npc_o  (fetch_pc_o)
    );

endmodule
