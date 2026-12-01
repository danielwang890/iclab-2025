# SystemVerilog Verification Testbench: Coverage and Assertions

A stimulus generator with a golden model, 5 covergroups that cover 7 coverage specs, and 26 SVA assertions for 9 protocol specs. The design under test is a role-playing-game controller with an AXI4-Lite DRAM. Coverage was measured in Cadence IMC.

Lab 10 of the Integrated Circuit Design Laboratory (ICLAB), NYCU, Fall 2025.

## Problem

The design under test (DUT) is the controller from the previous lab. It keeps 256 player records of 12 bytes each in DRAM and supports five actions: Login, Level_Up, Battle, Use_Skill, and Check_Inactive. Each action reads a record over AXI4-Lite, updates it, writes it back, and reports a warning code and a `complete` flag.

The lab asks for two files, which are tested separately:

- **`PATTERN.sv`** generates stimulus inside SystemVerilog, without reading test vectors from a file, and checks every output against a golden model. It runs against the course's reference design and against 7 deliberately broken designs, and it has to print `Wrong Answer` and stop on each broken one.
- **`CHECKER.sv`** holds the covergroups and assertions. It runs against hidden test cases in which the course's own pattern breaks a spec, and it has to fire the right assertion each time.

Coverage had to reach 100%. Simulation time was part of the score.

| Coverage spec | Goal |
|---|---|
| 1–3 | Each training type × mode combination at least 200 times (4 × 3 cross) |
| 4 | Each of 256 player numbers at least twice |
| 5 | Each of the 25 action → action transitions at least 200 times |
| 6 | MP-cost values in 32 automatic bins, each hit once |
| 7 | Each of the 6 warning codes at least 20 times |

## Design

![Testbench block diagram](docs/tb_block_diagram.svg)

### Stimulus: a directed order with random values

The order of actions follows a fixed schedule; the values inside each action are random. The 6,406 operations start with a run of one action, then alternate that action with each of the others, and so on through all five actions. This hits every one of the 25 transitions, self-transitions included, at least 200 times. The Level_Up operations step through the 12 type × mode combinations so that each cross bin also reaches 200.

The values are random: player numbers, calendar-valid dates, monster and MP attributes, a 0–3 cycle gap between inputs, and a 1–4 cycle gap between operations.

### Golden model

Each action has a SystemVerilog task that follows the spec: date arithmetic for Login and Check_Inactive, four training types × three difficulty modes for Level_Up, damage and saturation rules for Battle, and the skill-cost rule for Use_Skill. Level_Up type B and Use_Skill need the four values in sorted order, so the model includes a three-stage, 4-input bitonic sort that also tracks the original indices. The model keeps its own copy of DRAM, loaded from `dram.dat` and updated after every operation, so results carry correctly from one operation to the next.

### Assertions

| Spec | What it checks | Assertions |
|---|---|---|
| 1 | All outputs are zero after reset | 1 |
| 2 | Each action finishes within 1,000 cycles of its last input | 5 (one per action) |
| 3 | `complete = 1` implies no warning | 1 |
| 4 | Each input arrives 1–4 cycles after the previous one, in the order its action expects | 5 (one per action) |
| 5 | No two input-valid signals overlap | 6 |
| 6 | `out_valid` lasts exactly one cycle | 1 |
| 7 | The next action starts 1–4 cycles after `out_valid` | 1 |
| 8 | Input dates are real calendar dates | 4 (month, 31-, 30-, 28-day months) |
| 9 | `AR_VALID` and `AW_VALID` never overlap | 2 |

Specs 2 and 4 are written per action, as SVA sequences. Each one describes that action's input order (for example Battle: player number, then three monster attributes, each 1–4 cycles apart), and the latency check is triggered only when the complete sequence has been seen.

## Results

| Metric | Value |
|---|---|
| Covergroup coverage | 100% |

## Files

| Path | Contents |
|---|---|
| [`tb/PATTERN.sv`](tb/PATTERN.sv) | Stimulus generator, golden model and output checks |
| [`tb/CHECKER.sv`](tb/CHECKER.sv) | 5 covergroups and 26 assertions |
| [`tb/Usertype.sv`](tb/Usertype.sv) | Shared type definitions (course template plus my state types) |
| [`docs/tb_block_diagram.svg`](docs/tb_block_diagram.svg) | Block diagram above |

The design under test and the course's interface definitions aren't included.

---

*The specification, the interface and the type package template come from the NYCU ICLAB course (Prof. Chen-Yi Lee), Fall 2025. The pattern, the checker and the golden model are my own.*
