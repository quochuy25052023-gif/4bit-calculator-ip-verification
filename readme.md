# 4-bit Calculator IP Core — RTL Design & SystemVerilog Verification

A parameterized 4-bit Calculator IP Core (`calc_ip_core`) designed in Verilog HDL and verified using an industry-standard **Layered SystemVerilog Testbench** featuring Constrained Random Verification (CRV), a Golden Reference Model, Functional Coverage Closure, SystemVerilog Assertions (SVA), and Mutation Testing.

---

## Key Verification Highlights

| Metric | Result | Details |
| :--- | :---: | :--- |
| **Simulation Checks** | **505 / 505 PASS** | 0 mismatches across all 13 DUT outputs |
| **Functional Coverage** | **100.00%** | Closed from 95% $\rightarrow$ 100% via stimulus tuning |
| **SVA Protocol Checks** | **4 / 4 PASS** | 0 assertion violations across all clock cycles |
| **Mutation Testing** | **3 / 3 KILLED (100%)** | Validated both SVA and Scoreboard bug-catching sensitivity |

---

## 1. RTL Architecture (`calc_ip_core`)

The DUT is parameterized with `DATA_WIDTH = 4` and `FIFO_DEPTH = 8`, structured into three modular sub-blocks:

* **`fsm_ctrl.v` (4-State Control FSM):** Manages the calculation workflow across `ST1 (2'b00)` $\rightarrow$ `ST2 (2'b01)` $\rightarrow$ `ST3 (2'b10)` $\rightarrow$ `ST4 (2'b11)` using `next`, `save`, and `read_en` control pulses, with `flag_ack` preventing duplicate execution and a registered 1-cycle `fifo_wr_en` strobe.
* **`alu_unit.v` (Arithmetic Logic Unit):** Executes 4 operations based on `reg_op`: `ADD (00)`, `SUB B-A (01)`, `AND (10)`, and `OR (11)`. Generates 4 status flags: Zero (`flag_z`), Negative (`flag_n`), Carry (`flag_c`), and Signed Overflow (`flag_o`).
* **`sync_fifo.v` (History Buffer):** An 8-entry synchronous FIFO storing past calculation results (`hist_data`) with full/empty protection (`fifo_full`, `fifo_empty`).



---

## 2. Verification Architecture

The testbench follows a modular, layered OOP architecture in SystemVerilog to separate stimulus generation, pin-level driving, bus observation, and self-checking:

```text
Generator ──(gen2drv mailbox)──► Driver ──► [ calc_if (Clocking Blocks + SVA) ] ──► DUT (calc_ip_core)
                                                        │
Scoreboard (Golden Model + Coverage) ◄──(mon2scb)── Monitor
```

* **`calc_if.sv`:** Bundles all DUT signals with `drv_cb` / `mon_cb` clocking blocks (`input #1step output #1`) to eliminate simulation race conditions, `DRV` / `MON` modports, and 4 concurrent SVA properties.
* **`calc_txn.sv`:** Transaction class using Constrained Randomization (`dist`) to heavily target corner operands (`0, 7, 8, 15`) and control combinations (including simultaneous `save` and `next`).
* **`calc_gen.sv` & `calc_drv.sv`:** Generates randomized stimulus sequences and drives them synchronously via `virtual calc_if.DRV` after an initial 2-cycle asynchronous reset sequence.
* **`calc_mon.sv`:** Passively samples all 20 input/output signals on every `mon_cb` edge and forwards transaction objects to the Scoreboard.
* **`calc_scb.sv`:** Implements a cycle-accurate **Golden Reference Model** (using a high-level SystemVerilog `queue` for independent FIFO modeling to avoid common-mode failure) and an embedded `covergroup cg_calc`.

---

## 3. Functional Coverage & Coverage Closure

The `cg_calc` covergroup tracks:
* **`cp_state`:** All 4 FSM states (`ST1`..`ST4`).
* **`cp_op` & `cp_flag_{o,n,z,c}`:** Sampled on the exact cycle ALU results stabilize (`iff (wr_en)`).
* **`cx_op_ovf` (`cross cp_op, cp_flag_o`):** Verifies overflow behavior across arithmetic operations while excluding impossible logic-operation overflow bins via `ignore_bins`.
* **`cp_fifo_empty` & `cp_fifo_full`:** Both `0` and `1` transitions verified.
* **`cp_corner_save_next`:** All 4 combinations of `{save, next}`, including simultaneous assertion (`2'b11`).

### Coverage Closure Case Study (95% $\rightarrow$ 100%)
* **Initial Run:** Achieved `Pass = 505 ; Fail = 0`, but total Functional Coverage stalled at **95.00%** because `cp_fifo_full` was stuck at **50.00%** (FIFO never reached 8 consecutive entries).
* **Root Cause Analysis:** Filling the 8-deep FIFO requires ~50–60 uninterrupted clock cycles. The initial reset constraint (`rst_n dist {1 := 95, 0 := 5}`) triggered an asynchronous reset every ~20 cycles on average, clearing the FIFO before it could fill.
* **Fix & Closure:** Tuned the reset distribution to `rst_n dist {1 := 99, 0 := 1}`, allowing sustained write bursts and closing **`cp_fifo_full` to 100.00%** and **total Functional Coverage to 100.00%**.

---

## 4. SystemVerilog Assertions (SVA)

Four concurrent assertions are bound directly inside `calc_if.sv` (`@(posedge clk) disable iff (!rst_n)`):

| Assertion Label | Property Verified | Status |
| :--- | :--- | :---: |
| `a_fifo_mutex` | `fifo_full` and `fifo_empty` are never asserted simultaneously | PASS |
| `a_fsm_next` | When `next == 1`, `curr_state` advances by `2'b01` (with wrap-around) on the next cycle | PASS |
| `a_fsm_hold` | When `next == 0`, `curr_state` remains `$stable` on the next cycle | PASS |
| `a_logic_no_ovf_c` | For `AND`/`OR` operations executed at `ST4`, `flag_c` and `flag_o` must be `0` on the next cycle | PASS |

---

## 5. Mutation Testing (Testbench Validation)

To prove the testbench does not produce false passes, 3 deliberate RTL bugs (mutants) were injected one at a time and reverted after verification:

| Mutant ID | Target Module | Injected RTL Bug | Detection Mechanism | Result |
| :---: | :--- | :--- | :--- | :---: |
| **M1** | `fsm_ctrl.v` | Wrong transition: `ST3` jumps to `ST1` instead of `ST4` on `next` | Caught immediately by SVA `a_fsm_next` & Scoreboard | **KILLED** |
| **M2** | `alu_unit.v` | Forced `flag_o = 1'b1` during `OR` (`2'b11`) operation | Caught immediately by SVA `a_logic_no_ovf_c` & Scoreboard | **KILLED** |
| **M3** | `sync_fifo.v` | Removed `!fifo_full` write-protection guard (`wr_valid = wr_en`) | Caught by Scoreboard Golden `queue` (`Pass = 413 ; Fail = 92`) | **KILLED** |

> **Key Takeaway:** Mutant M3 demonstrated the synergy between Coverage Closure and Mutation Testing—without closing `cp_fifo_full` to 100%, the FIFO overflow bug would have survived undetected.

---

## 6. Repository Structure

```text
calc-ip-core-sv-verification/
├── rtl/                        # Synthesizable Verilog RTL
│   ├── alu_unit.v
│   ├── sync_fifo.v
│   ├── fsm_ctrl.v
│   └── calc_ip_core.v
├── tb/                         # SystemVerilog Verification Environment
│   ├── calc_if.sv
│   ├── calc_txn.sv
│   ├── calc_gen.sv
│   ├── calc_drv.sv
│   ├── calc_mon.sv
│   ├── calc_scb.sv
│   ├── calc_env.sv
│   └── tb_top.sv
├── docs/                       # Diagrams, waveforms, and simulation logs
├── .gitignore
└── README.md
```

---

## 7. How to Run Simulation

This project requires a SystemVerilog simulator supporting OOP, Constrained Randomization, Functional Coverage, and SVA (e.g., **Synopsys VCS**, **Aldec Riviera-PRO**, **Siemens Questa**, or **Cadence Xcelium**).

### Option A: EDA Playground
1. Paste the RTL files in `rtl/` into `design.sv` (order: `alu_unit.v` $\rightarrow$ `sync_fifo.v` $\rightarrow$ `fsm_ctrl.v` $\rightarrow$ `calc_ip_core.v`).
2. Paste the Testbench files in `tb/` into `testbench.sv` (order: `calc_if` $\rightarrow$ `calc_txn` $\rightarrow$ `calc_gen` $\rightarrow$ `calc_drv` $\rightarrow$ `calc_mon` $\rightarrow$ `calc_scb` $\rightarrow$ `calc_env` $\rightarrow$ `tb_top`).
3. Select **Synopsys VCS** or **Aldec Riviera-PRO** (add `-acdb` in Compile Options for Riviera-PRO), enable **Open EPWave after run**, and click **Run**.

### Expected Console Output
```text
Pass = 505 ; Fail = 0
Functional Coverage = 100.00%
  - State      : 100.00%
  - Op x Ovf   : 100.00%
  - FIFO Full  : 100.00%
  - Save & Next: 100.00%
```