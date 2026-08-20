# AXI4-Lite Slave — UVM Functional Verification

A self-checking UVM verification environment for a 4-register AXI4-Lite slave, built from scratch: RTL design, full UVM testbench (driver/monitor/scoreboard/agent/env), constrained-random + directed stimulus, functional coverage closure, and Perl-based regression triage automation.

## Overview

- **DUT**: `rtl/axi4lite_slave.sv` — a 4×32-bit read/write register file behind a standard AXI4-Lite slave interface, with correct SLVERR response handling for out-of-range addresses.
- **Verification**: a complete UVM 1.2 environment (`tb/`) built in Vivado xsim — sequence items, a driver that converts transactions into real bus handshakes, a passive monitor with functional coverage, a self-checking scoreboard with an independent reference model, and both directed and constrained-random sequences.
- **Automation**: a Perl script (`scripts/triage.pl`) that parses simulation logs, independently re-counts real `UVM_ERROR` occurrences (rather than trusting the simulator's own summary line), and produces a pass/fail verdict — including a sanity check that catches disagreement between the two.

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

## Bugs found during development

Documenting these because finding and fixing them *is* the verification work:

1. **Address decode bug** — the DUT's original address-valid check only examined the register-select bits (`addr[3:2]`), ignoring all higher address bits entirely, so out-of-range addresses silently aliased to valid registers instead of returning SLVERR. Found by widening the address bus and re-testing, not by inspection.
2. **Constraint looseness** — an early `addr inside {[0:0xC]}` range constraint allowed unintended intermediate address values that happened to alias to valid registers via truncated bits, producing misleading "different-looking but functionally redundant" stimulus. Fixed by switching to an explicit value-set constraint.
3. **Coverage gap invisible to error-count alone** — an early 8-transaction regression passed with 0 scoreboard errors but only 92.5% functional coverage; three registers had never been *written*, only read, across the whole run. The bug wasn't in the DUT — it was a testing gap the error count alone could not have revealed.
4. **Triage script trusted the wrong signal** — an early version of the Perl triage script correctly detected a synthetic injected error and correctly flagged a sanity-check mismatch, but the final PASS/FAIL verdict was still keyed off the simulator's self-reported count rather than the script's own independently-verified count — meaning it could report PASS on a run it had itself flagged as suspect. Caught by deliberately testing the script against a known-bad log, not just a known-good one.

## Skills demonstrated

RTL design (SystemVerilog), UVM methodology (sequence items, driver/monitor/sequencer/agent/env architecture, factory, config_db, phasing, objections), constrained-random and directed verification, functional coverage (coverpoints, cross coverage, coverage-driven debug), self-checking scoreboards with reference models, and Perl-based log parsing/regression triage automation.
