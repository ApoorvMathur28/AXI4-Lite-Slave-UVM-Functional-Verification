# AXI4-Lite Slave — UVM Functional Verification

A self-checking UVM verification environment for a 4-register AXI4-Lite slave, built from scratch: RTL design, full UVM testbench (driver/monitor/scoreboard/agent/env), constrained-random + directed stimulus, functional coverage closure, and Perl-based regression triage automation.

## Overview

- **DUT**: `rtl/axi4lite_slave.sv` — a 4×32-bit read/write register file behind a standard AXI4-Lite slave interface, with correct SLVERR response handling for out-of-range addresses.
- **Verification**: a complete UVM 1.2 environment (`tb/`) built in Vivado xsim — sequence items, a driver that converts transactions into real bus handshakes, a passive monitor with functional coverage, a self-checking scoreboard with an independent reference model, and both directed and constrained-random sequences.
- **Automation**: a Perl script (`scripts/triage.pl`) that parses simulation logs, independently re-counts real `UVM_ERROR` occurrences (rather than trusting the simulator's own summary line), and produces a pass/fail verdict — including a sanity check that catches disagreement between the two.
- **Physical design**: the same RTL taken to a finished GDSII layout in the SKY130 process with the open-source LibreLane/OpenROAD flow (`asic/`) — timing met at 100 MHz, with clean DRC, LVS and antenna checks.

## Results

- **0 errors** across a 34-transaction mixed directed + constrained-random regression
- **100% functional coverage** (address × read/write cross coverage, response type coverage)
- Scoreboard independently verified: every read checked against an internally-tracked register mirror, not just against the DUT's own reported response

## Architecture

```
axi_test (uvm_test)
 └─ axi_env (uvm_env)
     ├─ axi_agent (uvm_agent)
     │   ├─ axi_sequencer
     │   ├─ axi_driver ──────► drives axi_if ──► DUT
     │   └─ axi_monitor ◄──── samples axi_if ◄── DUT
     │        └─ functional coverage (covergroup)
     └─ axi_scoreboard ◄──── analysis port from monitor
          └─ independent register mirror model
```

Sequences (`axi_basic_sequence` — constrained-random, `axi_directed_sequence` — explicit register writes) run against the sequencer; the same driver/monitor/scoreboard structure checks both without modification, demonstrating the standard UVM separation between stimulus and environment.

## How to build and run

Requires Vivado (xsim, with bundled UVM 1.2).

```bash
xvlog -sv -L uvm rtl/axi4lite_slave.sv tb/axi_if.sv tb/axi_transaction.sv tb/axi_sequencer.sv tb/axi_driver.sv tb/axi_sequence.sv tb/axi_directed_sequence.sv tb/axi_monitor.sv tb/axi_scoreboard.sv tb/axi_agent.sv tb/axi_env.sv tb/axi_test.sv tb/tb_top.sv
xelab tb_top -s uvm_sim -L uvm
xsim uvm_sim -R
```

To run the regression triage script against a saved log:

```bash
xsim uvm_sim -R > logs/run.log
perl scripts/triage.pl
```

## RTL to GDSII (SKY130)

The RTL was taken through an open-source physical design flow, LibreLane 3.1.0 (Yosys, OpenROAD, Magic, Netgen, KLayout), to a finished layout in the SkyWater 130 nm process.

<img src="asic/layout.png" alt="Finished layout of axi4lite_slave in SKY130" width="480">

| Check | Result |
|---|---|
| Clock | 100 MHz (10 ns period) |
| Worst setup slack | +5.09 ns (slow corner: 100 °C, 1.60 V) |
| Worst hold slack | +0.10 ns (fast corner: −40 °C, 1.95 V) |
| DRC (Magic and KLayout), LVS (Netgen), antenna | 0 errors |
| Max slew and max capacitance | 0 violations |
| Gate-level simulation of the final netlist | 10 of 10 checks pass |
| Die size | 144.8 × 155.5 µm, 68% utilization |
| Flip-flops | 180 |
| Power (tool estimate) | about 2.5 mW |

- **Slew fix** — the first run had 22 pins over the 0.75 ns slew limit in the slow corner (worst 0.93 ns), all on three control nets that each drive 8 to 10 bits, such as the byte write enables. Setting `DESIGN_REPAIR_MAX_SLEW_PCT: 40` cleared all of them and raised the worst setup slack from 2.91 ns to 5.09 ns.
- **Known limits** — this is a block-level layout with no I/O pads, and the I/O timing uses LibreLane's default constraints (20% of the clock period). One max-fanout warning remains on the root clock buffer (16 loads against a guideline of 10); its slew and timing are within limits.

To reproduce it, with LibreLane 3.1.0 and its SKY130 PDK installed:

```bash
cd asic

# RTL simulation with a plain SystemVerilog testbench (Icarus Verilog cannot run UVM)
iverilog -g2012 -o sim ../rtl/axi4lite_slave.sv tb/axi_slave_tb.sv
vvp sim +stall

# RTL to GDSII; results go to asic/runs/
librelane config.yaml

# Gate-level simulation of the final netlist
CELLS=~/.ciel/sky130A/libs.ref/sky130_fd_sc_hd/verilog
RUN=$(ls -td runs/* | head -1)
iverilog -g2012 -DFUNCTIONAL -DUNIT_DELAY=#1 -o gatesim $CELLS/sky130_fd_sc_hd.v $CELLS/primitives.v $RUN/final/nl/*.v tb/axi_slave_tb.sv
vvp gatesim +stall
```

## Bugs found during development

Documenting these because finding and fixing them *is* the verification work:

1. **Address decode bug** — the DUT's original address-valid check only examined the register-select bits (`addr[3:2]`), ignoring all higher address bits entirely, so out-of-range addresses silently aliased to valid registers instead of returning SLVERR. Found by widening the address bus and re-testing, not by inspection.
2. **Constraint looseness** — an early `addr inside {[0:0xC]}` range constraint allowed unintended intermediate address values that happened to alias to valid registers via truncated bits, producing misleading "different-looking but functionally redundant" stimulus. Fixed by switching to an explicit value-set constraint.
3. **Coverage gap invisible to error-count alone** — an early 8-transaction regression passed with 0 scoreboard errors but only 92.5% functional coverage; three registers had never been *written*, only read, across the whole run. The bug wasn't in the DUT — it was a testing gap the error count alone could not have revealed.
4. **Triage script trusted the wrong signal** — an early version of the Perl triage script correctly detected a synthetic injected error and correctly flagged a sanity-check mismatch, but the final PASS/FAIL verdict was still keyed off the simulator's self-reported count rather than the script's own independently-verified count — meaning it could report PASS on a run it had itself flagged as suspect. Caught by deliberately testing the script against a known-bad log, not just a known-good one.
5. **Read accepted while the previous response was still waiting** — the DUT raised `ARREADY` for a new read even when `RVALID` was still high and waiting for `RREADY`. The read data channel only takes a new address while `RVALID` is low, so the second read was accepted but never answered. The UVM regression could not catch this, even at 100% functional coverage, because the driver raises `RREADY` together with `ARVALID`, so a response is never left waiting. Found with a directed test that holds `RREADY` low (`asic/tb/axi_slave_tb.sv`, `+stall`), and fixed by also requiring `~RVALID` before accepting a read address.

## Skills demonstrated

RTL design (SystemVerilog), UVM methodology (sequence items, driver/monitor/sequencer/agent/env architecture, factory, config_db, phasing, objections), constrained-random and directed verification, functional coverage (coverpoints, cross coverage, coverage-driven debug), self-checking scoreboards with reference models, Perl-based log parsing/regression triage automation, and RTL-to-GDSII physical design with open-source tools (LibreLane, OpenROAD, Magic, Netgen, KLayout, SKY130).
