# 128-Point NTT Across Three Clock Domains

A number theoretic transform with Montgomery modular multiplication. The input crosses into the compute clock through a handshake synchronizer, and the results cross out through an asynchronous FIFO. Written in Verilog, with clock-domain crossings checked in JasperGold. TSRI 0.18 µm.

Lab 7 of the Integrated Circuit Design Laboratory (ICLAB), NYCU, Fall 2025.

## Problem

A polynomial with 128 coefficients of 4 bits each arrives in the `clk1` domain (14.1 ns) as 16 words of 32 bits. The design must:

1. Move it into the `clk2` domain (10.1 ns) through a handshake synchronizer.
2. Compute the 128-point NTT there, modulo Q = 12289, using the given twiddle factors and Montgomery multiplication (R = 2¹⁶, Q′ = 12287).
3. Move the 128 results into the `clk3` domain through a FIFO synchronizer built on a course-provided 64×16 dual-port SRAM, and output them one per cycle. Gaps between outputs are allowed.

`clk3` runs at 3.1, 4.1, 11.1 or 20.7 ns in RTL simulation, so the FIFO has to work whether the reader is faster or slower than the writer. Latency must stay under 5,000 `clk3` cycles, counted from the end of the input to the last output. Area must stay under 2,000,000 µm², no DesignWare IP is allowed, and the JasperGold CDC check must report no violations. The score is latency × area.

## Design

![NTT block diagram](docs/ntt_block_diagram.svg)

### Input: handshake synchronizer (`clk1` → `clk2`)

The `clk1` module buffers all 16 input words, then sends them one at a time whenever the synchronizer is idle. The synchronizer holds the word in a source register and raises `sreq`. `sreq` and `dack` each cross through the course's two-flop synchronizer. The 32-bit data bus doesn't need its own synchronizer, because it stays stable while the request is high. On the `clk2` side, `dvalid` stays high for as long as the request is visible, so the receiving module stores a word only on the first cycle of each valid run.

### NTT core (`clk2`)

The 128 coefficients sit in a 128×16 register array. One butterfly unit does all the work: 7 stages of 64 butterflies, one butterfly per cycle, 448 cycles in total. The stages run back to back with no bubbles. The butterfly is a three-step pipeline:

1. Read x[j + ht] and the stage's twiddle factor. All 128 twiddle factors are hard-wired constants.
2. Multiply (16 × 14 bits) into a register.
3. Montgomery reduction: y = (x · Q′) mod 2¹⁶, z = (x + y·Q) / 2¹⁶, and subtract Q if z ≥ Q. Then the modular add and subtract with x[j], writing both results back.

Read and write addresses for each stage come from the same counter, shifted by the stage's half-width.

### Output: asynchronous FIFO (`clk2` → `clk3`)

The FIFO stores data in the 64×16 dual-port SRAM. Each side keeps a 7-bit binary counter and a Gray-coded copy, and each Gray pointer crosses to the other clock through a two-flop bus synchronizer. The FIFO is full when the write pointer equals the synchronized read pointer with its top two bits inverted, and empty when the two pointers are equal. Both flags are registered.

When the FIFO fills, the `clk2` module holds its output and waits. On the read side, the SRAM's read latency is covered by delaying the empty flag two cycles before it drives `out_valid`.

## Results

| Metric | Value |
|---|---|
| Clocks (fixed by the spec) | clk1 14.1 ns, clk2 10.1 ns, clk3 3.1–20.7 ns |
| NTT compute time | 448 butterfly cycles in `clk2` |

## Files

| Path | Contents |
|---|---|
| [`rtl/DESIGN_module.v`](rtl/DESIGN_module.v) | `CLK_1_MODULE` (input buffer), `CLK_2_MODULE` (NTT core), `CLK_3_MODULE` (output) |
| [`rtl/Handshake_syn.v`](rtl/Handshake_syn.v) | Handshake synchronizer |
| [`rtl/FIFO_syn.v`](rtl/FIFO_syn.v) | Asynchronous FIFO with Gray-coded pointers |
| [`docs/ntt_block_diagram.svg`](docs/ntt_block_diagram.svg) | Block diagram above |

Not included: the course's top module, its two-flop synchronizer cells, the dual-port SRAM macro, and the testbench.

---

*The specification, the module interfaces and the file header come from the NYCU ICLAB course (Prof. Chen-Yi Lee), Fall 2025. The architecture and the RTL inside the three modules and both synchronizers are my own.*
