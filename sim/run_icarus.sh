#!/usr/bin/env bash
# run_icarus.sh -- Steps 1-3: directed test on Icarus Verilog (bash/WSL)
# Usage: from the project root:  bash sim/run_icarus.sh
set -e
echo "== Compiling directed testbench with Icarus (-g2012) =="
iverilog -g2012 -o sim/directed.vvp rtl/sync_fifo.sv tb/directed_tb.sv
echo "== Running simulation =="
vvp sim/directed.vvp
echo ""
echo "Waveform written to dump.vcd -- view with:  gtkwave dump.vcd"
