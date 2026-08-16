# run_icarus.ps1 -- Steps 1-3: directed test on Icarus Verilog (Windows/PowerShell)
# Usage:  from the project root:  ./sim/run_icarus.ps1
Write-Host "== Compiling directed testbench with Icarus (-g2012) =="
iverilog -g2012 -o sim/directed.vvp rtl/sync_fifo.sv tb/directed_tb.sv
if ($LASTEXITCODE -ne 0) { Write-Host "Compile failed."; exit 1 }

Write-Host "== Running simulation =="
vvp sim/directed.vvp

Write-Host ""
Write-Host "Waveform written to dump.vcd -- view with:  gtkwave dump.vcd"
