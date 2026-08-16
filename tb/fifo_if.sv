//======================================================================
// fifo_if.sv  --  Interface: one "cable bundle" for all FIFO signals
//----------------------------------------------------------------------
// An interface groups related signals so the testbench passes ONE handle
// around instead of a dozen loose wires. The clocking blocks below make
// driving/sampling race-free by aligning everything to the clock edge.
//======================================================================
interface fifo_if #(
    parameter int WIDTH = 8
)(
    input logic clk
);
    logic             rst_n;
    logic             wr_en;
    logic             rd_en;
    logic [WIDTH-1:0] din;
    logic [WIDTH-1:0] dout;
    logic             full;
    logic             empty;

    // DRIVER clocking block: outputs are driven just AFTER the posedge,
    // so they are stable well before the DUT samples them next edge.
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output rst_n, wr_en, rd_en, din;
        input  full, empty, dout;
    endclocking

    // MONITOR clocking block: samples the values that existed JUST BEFORE
    // the posedge -- i.e. exactly what the DUT acted on this cycle.
    clocking mon_cb @(posedge clk);
        default input #1step;
        input rst_n, wr_en, rd_en, din, dout, full, empty;
    endclocking

    modport DRV (clocking drv_cb);
    modport MON (clocking mon_cb);
endinterface
