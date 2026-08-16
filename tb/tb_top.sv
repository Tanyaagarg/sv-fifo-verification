//======================================================================
// tb_top.sv  --  Top-level harness for the FULL class-based environment
//----------------------------------------------------------------------
// Generates the clock, instantiates the interface + DUT, binds the
// assertions into the DUT, then launches the test.
// Run this on Questa / Riviera / EDA Playground (NOT Icarus).
//======================================================================
`timescale 1ns/1ps

module tb_top;
    import fifo_pkg::*;

    localparam int WIDTH = 8;
    localparam int DEPTH = 8;

    // Clock: 10 ns period.
    logic clk = 0;
    always #5 clk = ~clk;

    // The signal bundle.
    fifo_if #(.WIDTH(WIDTH)) intf (.clk(clk));

    // The Design Under Test.
    sync_fifo #(.WIDTH(WIDTH), .DEPTH(DEPTH)) dut (
        .clk   (clk),
        .rst_n (intf.rst_n),
        .wr_en (intf.wr_en),
        .rd_en (intf.rd_en),
        .din   (intf.din),
        .dout  (intf.dout),
        .full  (intf.full),
        .empty (intf.empty)
    );

    // Bind the assertion checker INTO every sync_fifo instance. Because it
    // lives inside the DUT scope, it can see the internal `count` net.
    bind sync_fifo fifo_assertions #(.WIDTH(WIDTH), .DEPTH(DEPTH)) fa (
        .clk   (clk),
        .rst_n (rst_n),
        .wr_en (wr_en),
        .rd_en (rd_en),
        .full  (full),
        .empty (empty),
        .count (count)
    );

    // Waveform dump (EDA Playground: tick "Open EPWave after run").
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_top);
    end

    // Kick off the test.
    fifo_test test;
    initial begin
        test = new(intf);
        test.run();
        $finish;
    end
endmodule
