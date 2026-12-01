# 16-bit RISC CPU with AXI4-Refilled SRAM Caches

A multi-cycle 16-bit processor whose instruction and data caches share one on-chip SRAM and refill from two DRAMs over AXI4 bursts. Written in Verilog, synthesized in TSRI 0.18 µm at a 3.7 ns clock.

Midterm project of the Integrated Circuit Design Laboratory (ICLAB), NYCU, Fall 2025.

## Problem

The CPU has sixteen 16-bit signed registers and runs a MIPS-like ISA with eight instructions:

| Instruction | Operation |
|---|---|
| ADD, SUB | rd = rs ± rt |
| SLT | rd = (rs < rt) |
| MULT | rd = low 16 bits of rs × rt |
| LOAD, STORE | rt ↔ DM[(rs + imm) × 2 + 0x1000] |
| BEQ | if rs == rt: pc = pc + 1 + imm |
| J | pc = address |

Instructions come from a read-only instruction DRAM and data from a read/write data DRAM. Both sit behind an AXI4 interface (two read channels, one write channel, 16-bit data) and cover addresses 0x1000–0x2FFF. After each finished instruction the CPU drops `IO_stall` for one cycle, and the testbench then compares every register with a golden model. It also checks the data DRAM every 10 instructions.

The design must use SRAM. The score is (total cycles × clock period)² × area, with area under 2,000,000 µm² and a clock period of 20 ns or less. DRAM latency is 1–20 cycles in the functional test and 100–1000 cycles in the performance test. The spec also guarantees some locality: the next load/store address and branch target fall within about ±64 bytes of the current one.

## Design

![RISC CPU block diagram](docs/cpu_block_diagram.svg)

The core is a multi-cycle FSM, not a pipeline. Each instruction goes through fetch (`IF0`, `IF1`), decode (`ID`), and then its own short path.

### One SRAM, two caches

A single 256×16 SRAM holds both caches. Address bit 7 picks the half: the upper 128 words cache instructions and the lower 128 words cache data. Each half holds one 128-word block (256 bytes of DRAM) and has its own 6-bit tag register, which stores address bits [13:8].

- **Miss:** the FSM issues one AXI4 INCR burst with `ARLEN = 127` and writes all 128 returned words into that half of the SRAM. With 100–1000 cycles of DRAM latency, that latency is paid once per 128 words.
- **Store:** write-through, as a single-beat AXI4 write (`AWLEN = 0`) to the data DRAM. If the address hits the data block, the SRAM copy is updated too. A store miss doesn't allocate.
- The instruction and data caches use separate AXI read channels (`ARADDR[63:32]` and `ARADDR[31:0]`), so each refill fills only its own half.

### Cycles per instruction (cache hit)

| Instruction | States | Cycles |
|---|---|---|
| J | ID → IF0 → IF1 | 3 |
| ADD / SUB / SLT / MULT | ID → EXE → SAVE → IF1 | 4 |
| BEQ | ID → BRANCH → IF0 → IF1 | 4 |
| LOAD | ID → CALC_LOAD → LOAD → LOAD_CD0 → LOAD_CD1 → IF1 | 6 |
| STORE | ID → CALC_STORE → STORE → AXI write → IF0 → IF1 | 7 + DRAM write wait |

R-type and LOAD skip `IF0`: in the write-back state the SRAM address already points at the next instruction, so the fetch read overlaps the register write. The ALU does ADD, SUB, SLT, and the 16×16 MULT in a single `EXE` cycle.

## Results

| Metric | Value |
|---|---|
| Clock period (synthesis and gate-level simulation) | 3.7 ns |

## Files

| Path | Contents |
|---|---|
| [`rtl/CPU.v`](rtl/CPU.v) | The complete CPU: FSM, register file, ALU, cache control, AXI4 master, SRAM instance |
| [`docs/cpu_block_diagram.svg`](docs/cpu_block_diagram.svg) | Block diagram above |

Not included: the SRAM macro files and the course's DRAM model and testbench.

---

*The specification, the port list and the register names come from the NYCU ICLAB course (Prof. Chen-Yi Lee), Fall 2025; the course header is kept at the top of `CPU.v`. The architecture and the RTL are my own.*
