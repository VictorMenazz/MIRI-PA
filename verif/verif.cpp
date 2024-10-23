#include <systemc.h>
#include "verif_top_v.h" // Adjust this to your top module

int sc_main(int argc, char* argv[]) {
    // Instantiate your top module
    verif_top_v tb_top("tb_top");

    // Start the simulation
    sc_start();

    return 0;
}

