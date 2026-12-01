# FP32 CNN Inference Engine

Convolution, max-pooling, activation, two fully connected layers and softmax, all in IEEE-754 single precision, built around one shared set of floating-point units. Written in Verilog, synthesized in TSRI 0.18 µm at a 20.0 ns clock.

Lab 4 of the Integrated Circuit Design Laboratory (ICLAB), NYCU, Fall 2025.

## Problem

All data are FP32 values, one per cycle per input bus. The design has two tasks.

**Task 0, a small CNN.** It receives two 6×6 input channels and, for each of two output channels, two 3×3 kernels.

1. Pad each input to 8×8, by replication or reflection depending on `mode`.
2. Convolve, and add the two input channels' results for each output channel.
3. Max-pool each 6×6 output in 3×3 windows, giving 2×2 per channel and 8 values in total.
4. Apply tanh or swish (`mode` again).
5. Fully connected layer 8 → 5 plus bias, then Leaky ReLU (α = 0.01).
6. Fully connected layer 5 → 3 plus bias, then softmax. The 3 probabilities are the output.

**Task 1, cost-constrained kernel selection.** It receives one 6×6 image, four kernels A–D, a cost for each kernel, and a capacity. The design must pick the subset of kernels whose total cost fits the capacity and whose summed convolution outputs are largest, and output it as a 4-bit mask. An empty subset is allowed.

Constraints: an error under 10⁻⁶ after converting to a real number, at most 150 cycles from the end of the input to the first output, a clock period of 45 ns or less, and area under 5,000,000 µm². The score is area² × latency × clock period. At least one DesignWare floating-point IP had to be used.

## Design

![CNN block diagram](docs/cnn_block_diagram.svg)

Every layer runs on the same units: 9 FP multipliers, 4 three-input FP adders (`DW_fp_sum3`, three to reduce 9 products to 3 and one to finish), one FP add/subtract, one FP compare, one FP exp, and one FP divider. A state machine hands them from one layer to the next.

### Padding as wiring

Each input channel sits in an 8×8 register array. The 36 interior registers load from the input bus. The 28 border registers reload every cycle from their interior neighbours through a 2-to-1 multiplexer chosen by `mode` (replication or reflection). Padding takes no cycles and no separate pass.

### Convolution starts before the input ends

Convolution starts 9 cycles after the first input, as soon as the first kernel pair has arrived. Each cycle computes one full 3×3 window (9 multiplies and the adder tree), and the window order stays just behind the incoming pixels. There are four passes of 36 windows each: image 0 × kernel 1-1, image 1 × kernel 1-2, image 0 × kernel 2-1, image 1 × kernel 2-2.

### Channel sum and max-pooling fused into the convolution

The first pass of each output channel stores its 6×6 result. During the second pass, each new window result is added to the stored value by the add/subtract unit and goes straight to the comparator, which updates the running maximum of its 3×3 pooling region. The summed 6×6 map is never stored. When the last window finishes, the four pooled values for that channel are ready.

### Activation, fully connected layers and softmax

- **tanh** is computed as (eˣ − e⁻ˣ)/(eˣ + e⁻ˣ). It takes two passes through the exp unit per value, so 2 cycles per value.
- **swish** is x/(1 + e⁻ˣ), one value per cycle. In both cases the exp, add/subtract and divide steps are pipelined across the 8 pooled values.
- **FC1:** 8 multipliers and the adder tree (with the bias) produce one output per cycle. The 9th multiplier computes 0.01·x on the same cycle, and the sign bit picks between x and 0.01·x, so Leaky ReLU costs no extra cycle.
- **FC2** uses 5 multipliers. The exp of each output is taken while FC2 runs. One `sum3` adds the three exponentials, and the divider produces the three probabilities on consecutive cycles.

### Task 1

While the input streams in, the design checks one of the 15 non-empty kernel subsets per cycle against the capacity, using integer adders, and keeps a list of the ones that fit. During convolution, each kernel's 36 outputs are accumulated into a single sum. Afterwards, each feasible subset's sums are added and compared with the best so far. The running best starts at 0, so if every feasible subset sums to a negative number, the empty mask wins.

## Results

| Metric | Value |
|---|---|
| Clock period | 20.0 ns |

## Files

| Path | Contents |
|---|---|
| [`rtl/CNN.v`](rtl/CNN.v) | The complete design, with DesignWare FP instances at the bottom |
| [`docs/cnn_block_diagram.svg`](docs/cnn_block_diagram.svg) | Block diagram above |

The DesignWare IP itself is licensed by Synopsys and isn't included. The course testbench isn't included either.

---

*The specification and the module's port list come from the NYCU ICLAB course (Prof. Chen-Yi Lee), Fall 2025. The architecture and the RTL are my own.*
