# Verification Test Plan — Synchronous FIFO

## 1. Purpose

Verify that `sync_fifo` (parameterizable `WIDTH`, `DEPTH`) behaves as a correct
first-in-first-out buffer under both directed and constrained-random stimulus,
and that all coverage goals are met with zero scoreboard or assertion errors.

## 2. DUT summary

| Property | Behaviour |
|----------|-----------|
| Clocking | Single clock, active-low async reset (`rst_n`) |
| Write    | Accepted when `wr_en & !full`; ignored when full (no overflow) |
| Read     | Accepted when `rd_en & !empty`; ignored when empty (no underflow) |
| Read data| `dout` combinationally shows the current head word |
| R+W same cycle | Both proceed when legal; occupancy unchanged |

## 3. Verification strategy

1. **Directed smoke test** (`directed_tb.sv`, Icarus): write A1/B2/C3, read
   back, confirm FIFO ordering and empty/full flags. Fast confidence check.
2. **Constrained-random** (`fifo_pkg.sv`, Questa/Riviera): 300 randomized
   transactions, write-biased 70/30 and read balanced 50/50 so the FIFO
   naturally swings between empty and full.
3. **Self-checking**: an independent queue-based reference model
   (scoreboard) predicts every read and flags mismatches automatically.
4. **Assertions**: SVA bound into the DUT continuously police the protocol.
5. **Coverage-driven closure**: run until the coverage goals below are met;
   if a bin stays empty, tighten/adjust constraints and re-run.

## 4. Functional coverage goals

| Coverpoint / Cross | Goal |
|--------------------|------|
| `cp_wr`, `cp_rd` (0 and 1) | both values hit |
| `cp_full` (0 and 1) | FIFO observed both not-full and **full** |
| `cp_empty` (0 and 1) | FIFO observed both not-empty and **empty** |
| `x_wr_rd` | simultaneous read+write cycle observed |
| `x_full_wr` | a write attempted while **full** observed |
| `x_empty_rd` | a read attempted while **empty** observed |

Target: **100% functional coverage**, 0 scoreboard errors, 0 assertion failures.

## 5. Assertions (protocol checks)

| Name | Rule |
|------|------|
| `ap_full_iff` | `full` ⇔ `count == DEPTH` |
| `ap_empty_iff` | `empty` ⇔ `count == 0` |
| `ap_not_both` | never `full && empty` simultaneously |
| `ap_no_overflow` | `count <= DEPTH` always |
| `ap_wr_when_full` | write while full (no read) leaves `count` unchanged |
| `ap_rd_when_empty` | read while empty (no write) leaves `count` unchanged |

## 6. Pass criteria

A run passes when **all** hold:
- Scoreboard reports `RESULT: PASS` (0 errors).
- No assertion fires.
- Functional coverage = 100%.

## 7. Known / intentional design choices

- At exactly `full`, a simultaneous read+write blocks the write for that
  cycle (write waits until a slot frees next cycle). The reference model and
  assertions mirror this, so it is treated as correct-by-design, not a bug.
