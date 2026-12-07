# Astuto — RV32IM Pipelined RISC-V Core

Astuto is a five-stage pipelined RISC-V core written in SystemVerilog, developed for the
Processor Architecture course of the Master in Innovation and Research in Informatics (MIRI) at
Universitat Politècnica de Catalunya (UPC).

**Authors:** Víctor Mena, Albert Azcarate

## Features

- **ISA:** RV32I base integer instruction set + M extension (multiplication), CSR instructions and `sret`
- **Pipeline:** Fetch → Decode → Arithmetic → Memory → Writeback
- **Reorder buffer (ROB)** for in-order commit and precise exceptions (`mcause`, `mtval`, `mepc`)
- **Bypass network** forwarding ALU, memory and multiplier results to earlier stages
- **Branch predictor** with pipeline flush on misprediction
- **Store buffer** with store-to-load forwarding
- **Instruction and data caches**, parameterizable set-associativity with tree-PLRU replacement
- **Virtual memory:** TLB and hardware page table walker (`satp`), user/supervisor modes
- **Performance counters:** `mcycle` and `minstret`

## Repository layout

| Path | Contents |
|------|----------|
| `rtl/` | Core RTL (`astuto.sv` top, pipeline stages, ROB, caches, PTW, store buffer) and SoC wrapper (`soc.sv`) |
| `rtl/astuto_pkg.sv` | Global configuration parameters (memory latency, cache geometry, ...) |
| `verif/` | Testbench (`tb_top.sv`) and performance benchmarks (matrix multiplication, memory copy, buffer sum) |
| `tests/` | Assembly tests and pre-compiled memory images |
| `doc/` | Core specification |
| `PA___Report.pdf` | Project report |

## Running a simulation

Requirements: [Verilator](https://www.veripool.org/verilator/) and [GTKWave](https://gtkwave.sourceforge.net/).

```sh
make compile   # build the simulator with Verilator
make run       # run the program loaded in verif/tb_top.sv
make waves     # open the waveform in GTKWave
```

The program to run is selected in `verif/tb_top.sv` through the `$readmemh` call.

## Performance

Performance is measured with the `mcycle` / `minstret` counters. On the memory-copy benchmark
(128 iterations) the core achieves an IPC of 0.59. See the report for details.
