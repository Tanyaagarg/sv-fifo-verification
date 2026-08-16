//======================================================================
// fifo_assertions.sv  --  SystemVerilog Assertions (SVA)
//----------------------------------------------------------------------
// These are automatic "protocol police". They watch the FIFO every clock
// and instantly flag any rule violation -- even ones our test forgot to
// check by hand. This module is `bind`-ed INTO the DUT (see tb_top.sv),
// which lets it read the DUT's internal `count`.
//======================================================================
module fifo_assertions #(
    parameter int WIDTH = 8,
    parameter int DEPTH = 8
)(
    input logic                        clk,
    input logic                        rst_n,
    input logic                        wr_en,
    input logic                        rd_en,
    input logic                        full,
    input logic                        empty,
    input logic [$clog2(DEPTH+1)-1:0]  count
);

    // 1) full must mean count==DEPTH, empty must mean count==0.
    ap_full_iff:  assert property (@(posedge clk) disable iff (!rst_n)
        full  == (count == DEPTH));
    ap_empty_iff: assert property (@(posedge clk) disable iff (!rst_n)
        empty == (count == 0));

    // 2) The FIFO can never be full and empty at the same time.
    ap_not_both:  assert property (@(posedge clk) disable iff (!rst_n)
        !(full && empty));

    // 3) No overflow: occupancy never exceeds DEPTH.
    ap_no_overflow: assert property (@(posedge clk) disable iff (!rst_n)
        count <= DEPTH);

    // 4) Writing while full (and not reading) must NOT change occupancy.
    ap_wr_when_full: assert property (@(posedge clk) disable iff (!rst_n)
        (full && wr_en && !rd_en) |=> (count == $past(count)));

    // 5) Reading while empty (and not writing) must NOT change occupancy.
    ap_rd_when_empty: assert property (@(posedge clk) disable iff (!rst_n)
        (empty && rd_en && !wr_en) |=> (count == $past(count)));

endmodule
