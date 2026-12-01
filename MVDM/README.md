# Motion Vector Difference Matching (MVDM) Accelerator

Half-pixel interpolation and SATD-based block matching for two video frames, written in Verilog and taken from RTL to GDSII in TSRI 0.18 µm. Gate-level clock: 4.8 ns. Post-layout: 11.6 ns.

Final project of the Integrated Circuit Design Laboratory (ICLAB), NYCU, Fall 2025.

## Problem

The design receives two 128×128 grayscale frames, L0 and L1, one 8-bit pixel per cycle, and has to store them in SRAM that I generated myself. It then receives 64 sets of motion vectors. Each set holds two points, and each point gives an integer position in L0 and in L1 plus a 1-bit half-pixel flag for x and for y.

For each point the design must:

1. Build a 10×10 block at that position in each frame. A half-pixel flag means the block is interpolated with the H.264 6-tap filter `[1, -5, 20, 20, -5, 1]`: horizontally, vertically, or both. In the 2-D case the horizontal result is not clipped before the vertical pass, so the intermediate needs a wider word. Pixels outside the frame repeat the nearest edge pixel.
2. Search 9 offsets in a 3×3 window. Offset (r, c) in L0 is paired with the mirrored offset (2−r, 2−c) in L1, and the cost is the SATD of the two 8×8 blocks: the residual is split into four 4×4 blocks, each goes through a 4×4 Hadamard transform, and the absolute coefficients are summed.
3. Report the best offset (4 bits) and its SATD (24 bits). The results for both points go out as one 56-bit word, LSB first, on a single output pin.

Constraints: at most 1,000 cycles from the last motion-vector input to the first output bit, a clock period of 20 ns or less, total cell area under 5,000,000 µm², no DesignWare IP, and a full place-and-route with no timing, DRC, or LVS violations.

## Design

![MVDM block diagram](docs/mvdm_block_diagram.svg)

The datapath is two identical interpolation pipelines (one per frame) feeding one shared SATD pipeline. An FSM runs the two points one after the other: `INPUT_L0 → INPUT_L1 → IDLE_NEWPT → FIR_FILTER_PT1 → SATD_PT1 → FIR_FILTER_PT2 → SATD_PT2 → OUTPUT`.

### Storage and edge handling

Each frame sits in its own 16384×8 single-port SRAM. During filtering, each pipeline reads one pixel per cycle. The x and y coordinates are clamped to [0, 127] before they form the address, so edge replication costs two comparators per axis and needs no special case in the filter.

### 6-tap filter without multipliers

Pixels stream from the SRAM into a 6-entry shift register. Symmetric pre-adders form A+F, B+E, and C+D, and the filter output is rewritten as

```
(A+F) − 5(B+E) + 20(C+D)  =  (AF − BE) + 4·(CD − BE) + 16·CD
```

That leaves two subtractions, two shifts, and two additions. There's a register stage after the pre-adders, then rounding (`+16 >>> 5` or `+512 >>> 10`) and clipping to 0–255.

The number of SRAM reads depends on the mode:

| Mode | Reads | How |
|---|---|---|
| None | 100 | 10×10 pixels copied straight into the buffer |
| Horizontal | 150 | 10 rows × 15 pixels; the first 5 outputs of each row are discarded while the window fills |
| Vertical | 150 | Same pattern, but the SRAM is read column by column, so the same streaming filter works and the buffer fills in transposed order |
| 2-D | 225 | 15 rows × 15 pixels, both passes in one stream (below) |

### Running both passes of the 2-D filter in one stream

Each frame has a 15×10 buffer of 17-bit entries. Rows 0–9 hold the finished 10×10 block. In 2-D mode, rows 10–14 become a 50-entry shift chain of unclipped horizontal results, so the entries at the head of each row are exactly 10, 20, … 50 results old: the same column, one to five rows back. The vertical filter takes its six taps from those five entries plus the newest horizontal result. The vertical pass therefore runs right behind the horizontal pass, with no second SRAM read and no separate line buffer. The 17-bit width is set by the unclipped horizontal intermediate.

### SATD pipeline

A counter from 0 to 35 walks through 9 offsets × 4 sub-blocks. On each cycle it selects a 4×4 window from each frame's buffer, at offset (r, c) in L0 and (2−r, 2−c) in L1, and pushes it through five registered stages:

1. 16 subtractors form the residual.
2. Column pass of the Hadamard transform (add/subtract only).
3. Row pass.
4. Absolute values and four row sums.
5. Accumulation over the four sub-blocks.

The pipeline finishes one 4×4 SATD per cycle, which is one search offset every 4 cycles. After the fourth sub-block, the total is compared with the best so far. The comparison is strict, so on a tie the lower offset index wins.

The SATD register is 18 bits, not the 24 bits of the output field. The worst case is 4 sub-blocks × 16 coefficients × (16 × 255) = 261,120, which is below 2¹⁸. The top 6 bits of the output field are tied to zero.

### Output

The 28 output bits for point 1 start shifting out while point 2's last SATDs are still in the pipeline. Point 2's 28 bits follow straight after.

## Results

| Metric | Value |
|---|---|
| Clock period, gate-level simulation | 4.8 ns |
| Cell area, synthesis | 2.27 mm² |
| Clock period, post-layout simulation | 11.6 ns |
| Chip area including I/O pads | 4.69 mm² |

The clock period more than doubled after place-and-route, from 4.8 ns to 11.6 ns.

## Files

| Path | Contents |
|---|---|
| [`rtl/MVDM.v`](rtl/MVDM.v) | The complete design: FSM, both interpolation pipelines, the SATD pipeline, output serializer, and SRAM instances |
| [`docs/mvdm_block_diagram.svg`](docs/mvdm_block_diagram.svg) | Block diagram above |

Not included: the course testbench and pattern files, the SRAM macro models generated with the memory compiler, the synthesized and post-layout netlists, and the layout database. They belong to the course or are covered by the foundry license.

---

*The specification and the module's port list come from the NYCU ICLAB course (Prof. Chen-Yi Lee), Fall 2025. The architecture and the RTL are my own.*
