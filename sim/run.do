# run.do -- Steps 4-7: FULL constrained-random + coverage + assertions env.
# For Siemens Questa / Aldec Riviera-PRO. On EDA Playground, add the same
# files (in this order) and select one of those simulators.
#
# Compile order matters: interface + DUT + assertions BEFORE the package,
# and the package BEFORE tb_top.
vlog -sv rtl/sync_fifo.sv \
        tb/fifo_if.sv \
        tb/fifo_assertions.sv \
        tb/fifo_pkg.sv \
        tb/tb_top.sv

# +acc keeps signals visible; -sv enables SystemVerilog.
vsim -voptargs=+acc tb_top

run -all

# Print a coverage summary (Questa syntax; Riviera uses acdb report).
coverage report -summary

quit -f
