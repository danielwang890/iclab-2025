# ICLAB 2025

Selected designs from the Integrated Circuit Design Laboratory (ICLAB) at National Yang Ming Chiao Tung University, Fall 2025, taught by Prof. Chen-Yi Lee. Every design is written in Verilog or SystemVerilog, synthesized in TSRI 0.18 µm, and checked in gate-level simulation. The final project also went through place-and-route.

| Design | What it is | Clock |
|---|---|---|
| [MVDM](MVDM) | Half-pixel interpolation and SATD block matching, RTL to GDSII | 4.8 ns gate-level, 11.6 ns post-layout |
| [RISC_CPU](RISC_CPU) | 16-bit multi-cycle CPU with SRAM caches refilled over AXI4 | 3.7 ns |
| [CNN](CNN) | FP32 convolution-to-softmax engine on shared floating-point units | 20.0 ns |
| [NTT](NTT) | 128-point NTT with handshake and asynchronous-FIFO clock crossings | 10.1 ns (compute clock, fixed) |
| [SV_Testbench](SV_Testbench) | Stimulus, golden model, covergroups and 26 SVA assertions | n/a |

Each folder has its own page with the problem, the design, a block diagram, and the source.

The course specifications, testbenches, memory macros and foundry files aren't included. Only my own RTL and testbench code is here.
