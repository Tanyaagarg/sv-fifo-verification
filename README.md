# Synchronous FIFO — Constrained-Random, Coverage-Driven UVM-lite Verification

A SystemVerilog verification environment for a synchronous FIFO, built as a
design-verification (DV) portfolio project. It demonstrates the full modern
DV flow — a layered testbench, constrained-random stimulus, functional
coverage, and SystemVerilog Assertions — without the weight of full UVM, so
every moving part is visible and readable.

## What's being verified

`rtl/sync_fifo.sv` — a parameterizable (`WIDTH`, `DEPTH`) synchronous FIFO:
combinational read of the head word, registered pointers/occupancy, writes
blocked when full, reads blocked when empty, and correct behaviour on a
simultaneous read+write.

## Testbench architecture

```
 Generator ──▶ Driver ──▶ [  DUT: sync_fifo  ] ──▶ Monitor ──┬─▶ Scoreboard  (PASS/FAIL)
 (recipes)    (drives)                            (observes)  └─▶ Coverage    (corner cases)
                                     ▲
                            Assertions bound in (protocol police)
```

| Component | Job |
|-----------|-----|
| **Generator** | Produces constrained-random transactions (write-biased, read balanced). |
| **Driver** | Turns each transaction into real pin activity on the interface. |
| **Monitor** | Passively samples the DUT and forwards observations. |
| **Scoreboard** | Independent reference-model (a queue); declares PASS/FAIL. |
| **Coverage** | `covergroup` proving full / empty / simultaneous-R+W were hit. |
| **Assertions** | SVA `bind`-ed into the DUT to catch overflow/underflow/flag bugs. |

## Repository layout

```
rtl/    sync_fifo.sv           the DUT
tb/     fifo_if.sv             interface (signal bundle + clocking blocks)
        fifo_pkg.sv            all TB classes (generator..test)
        fifo_assertions.sv     SVA checker (bound into DUT)
        tb_top.sv              top harness for the full env
        directed_tb.sv         simple directed test (Icarus-friendly)
sim/    run_icarus.ps1/.sh     run the directed test locally on Icarus
        run.do                 run the full env on Questa / Riviera
docs/   test_plan.md           verification plan & coverage goals
```

## How to run

**Directed test (local, Icarus Verilog + GTKWave):**
```bash
iverilog -g2012 -o sim/directed.vvp rtl/sync_fifo.sv tb/directed_tb.sv
vvp sim/directed.vvp
gtkwave dump.vcd
```

**Full env (constrained-random + coverage + assertions):**
Icarus does *not* support covergroups/SVA. Use
[EDA Playground](https://edaplayground.com) with **Aldec Riviera-PRO** or
**Siemens Questa**: add the five files listed in `sim/run.do` (in that order),
tick *Open EPWave after run*, and Run. See `docs/test_plan.md` for details.

## Status

- [x] Synchronous FIFO DUT
- [x] Interface with clocking blocks
- [x] Directed smoke test (Icarus)
- [x] Layered class-based testbench
- [x] Constrained-random stimulus
- [x] Functional coverage
- [x] SystemVerilog Assertions
