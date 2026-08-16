//======================================================================
// directed_tb.sv  --  Simple DIRECTED testbench (runs on Icarus Verilog)
//----------------------------------------------------------------------
// No classes, no covergroups, no assertions -- just plain SystemVerilog
// that Icarus (-g2012) can handle. This is Steps 1-3: write a few known
// values, read them back, and confirm they come out in order.
//
//   iverilog -g2012 -o sim/directed.vvp rtl/sync_fifo.sv tb/directed_tb.sv
//   vvp sim/directed.vvp
//   gtkwave dump.vcd
//======================================================================
`timescale 1ns/1ps

module directed_tb;
    localparam int WIDTH = 8;
    localparam int DEPTH = 8;

    logic             clk = 0;
    logic             rst_n;
    logic             wr_en, rd_en;
    logic [WIDTH-1:0] din, dout;
    logic             full, empty;

    // Instantiate the DUT (.* connects same-named ports automatically).
    sync_fifo #(.WIDTH(WIDTH), .DEPTH(DEPTH)) dut (.*);

    // 10 ns clock.
    always #5 clk = ~clk;

    int errors = 0;

    // Push one word.
    task automatic write(input logic [WIDTH-1:0] d);
        @(negedge clk);
        wr_en = 1; rd_en = 0; din = d;
        @(negedge clk);
        wr_en = 0;
    endtask

    // Pop one word (dout is combinational, so sample while rd_en is high).
    task automatic read(output logic [WIDTH-1:0] d);
        @(negedge clk);
        rd_en = 1; wr_en = 0;
        #1 d = dout;          // head is visible before the next posedge advances it
        @(negedge clk);
        rd_en = 0;
    endtask

    // Compare and tally.
    task automatic check(input logic [WIDTH-1:0] got, exp);
        if (got === exp) $display("  read %02h  (expected %02h)  OK",  got, exp);
        else begin
            $display("  read %02h  (expected %02h)  *** MISMATCH ***", got, exp);
            errors++;
        end
    endtask

    logic [WIDTH-1:0] r;

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, directed_tb);

        // Reset.
        wr_en = 0; rd_en = 0; din = 0; rst_n = 0;
        repeat (2) @(negedge clk);
        rst_n = 1;

        $display("[DIRECTED] empty=%0b full=%0b (expect empty=1)", empty, full);

        // Write three known values.
        write(8'hA1);
        write(8'hB2);
        write(8'hC3);
        $display("[DIRECTED] after 3 writes: empty=%0b full=%0b (expect empty=0)", empty, full);

        // Read them back -- must come out in the same order (FIFO!).
        read(r); check(r, 8'hA1);
        read(r); check(r, 8'hB2);
        read(r); check(r, 8'hC3);

        $display("[DIRECTED] after 3 reads: empty=%0b (expect empty=1)", empty);

        repeat (2) @(negedge clk);
        if (errors == 0) $display("[DIRECTED] RESULT: PASS");
        else             $display("[DIRECTED] RESULT: FAIL (%0d errors)", errors);
        $finish;
    end
endmodule
