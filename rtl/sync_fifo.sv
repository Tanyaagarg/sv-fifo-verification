//======================================================================
// sync_fifo.sv  --  Synchronous FIFO (the DUT: Design Under Test)
//----------------------------------------------------------------------
// A First-In-First-Out buffer with a single clock domain.
//   * WIDTH : bits per data word
//   * DEPTH : number of words the FIFO can hold
//
// Behaviour:
//   - Write accepted only when wr_en=1 AND fifo is not full.
//   - Read  accepted only when rd_en=1 AND fifo is not empty.
//   - dout continuously shows the current head word (combinational read).
//   - A write while full is IGNORED (no overflow).
//   - A read  while empty is IGNORED (no underflow).
//   - Simultaneous read+write while not-full/not-empty: both happen,
//     count stays the same.
//======================================================================
module sync_fifo #(
    parameter int WIDTH = 8,
    parameter int DEPTH = 8
)(
    input  logic             clk,
    input  logic             rst_n,   // active-low async reset
    input  logic             wr_en,
    input  logic             rd_en,
    input  logic [WIDTH-1:0] din,
    output logic [WIDTH-1:0] dout,
    output logic             full,
    output logic             empty
);

    // Address width for the memory, and counter width (0..DEPTH needs +1).
    localparam int AW   = (DEPTH > 1) ? $clog2(DEPTH) : 1;
    localparam int CNTW = $clog2(DEPTH + 1);

    logic [WIDTH-1:0] mem [0:DEPTH-1];
    logic [AW-1:0]    wr_ptr, rd_ptr;
    logic [CNTW-1:0]  count;          // how many words currently stored

    // Status flags are pure functions of the occupancy counter.
    assign full  = (count == DEPTH[CNTW-1:0]);
    assign empty = (count == '0);

    // Combinational read: dout always shows the oldest stored word.
    assign dout  = mem[rd_ptr];

    // A write/read only *actually* happens if it is legal this cycle.
    wire do_wr = wr_en && !full;
    wire do_rd = rd_en && !empty;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= '0;
            rd_ptr <= '0;
            count  <= '0;
        end else begin
            if (do_wr) begin
                mem[wr_ptr] <= din;
                wr_ptr      <= wr_ptr + 1'b1;
            end
            if (do_rd) begin
                rd_ptr <= rd_ptr + 1'b1;
            end
            // Update occupancy: +1 on write-only, -1 on read-only, else same.
            case ({do_wr, do_rd})
                2'b10:   count <= count + 1'b1;
                2'b01:   count <= count - 1'b1;
                default: count <= count;      // 2'b00 idle, 2'b11 balanced
            endcase
        end
    end

endmodule
