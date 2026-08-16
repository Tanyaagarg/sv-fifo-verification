//======================================================================
// fifo_pkg.sv  --  The layered testbench, as a set of cooperating classes
//----------------------------------------------------------------------
// This ONE package holds every verification component so it compiles
// cleanly on Questa, Riviera, and EDA Playground without include-path
// juggling. Read it top-to-bottom like an assembly line:
//
//   Generator -> (mailbox) -> Driver -> [ DUT ] -> Monitor ->(mailbox)->
//                                                     |-> Scoreboard (judge)
//                                                     `-> Coverage   (checklist)
//======================================================================
package fifo_pkg;

  //--------------------------------------------------------------------
  // 1) TRANSACTION -- one "test recipe card": what to do for one cycle.
  //--------------------------------------------------------------------
  class fifo_txn;
    // Stimulus fields (randomized by the generator):
    rand bit       wr_en;
    rand bit       rd_en;
    rand bit [7:0] din;

    // Response fields (filled in by the monitor after observing the DUT):
    bit [7:0] dout;
    bit       full;
    bit       empty;

    // CONSTRAINTS keep the randomness "legal and interesting":
    //   write ~70% of cycles, read ~50% of cycles. This naturally
    //   pushes the FIFO toward full sometimes and empty other times.
    constraint c_wr { wr_en dist {1 := 70, 0 := 30}; }
    constraint c_rd { rd_en dist {1 := 50, 0 := 50}; }

    // Deep copy so monitor can fan the same data out to two consumers.
    function fifo_txn copy();
      copy = new();
      copy.wr_en = wr_en; copy.rd_en = rd_en; copy.din = din;
      copy.dout = dout;   copy.full  = full;  copy.empty = empty;
    endfunction

    function void display(string tag = "");
      $display("[%0t] %s wr=%0b rd=%0b din=%02h | dout=%02h full=%0b empty=%0b",
               $time, tag, wr_en, rd_en, din, dout, full, empty);
    endfunction
  endclass

  //--------------------------------------------------------------------
  // 2) GENERATOR -- writes the test recipes (constrained-random).
  //--------------------------------------------------------------------
  class fifo_generator;
    mailbox #(fifo_txn) gen2drv;
    int num;

    function new(mailbox #(fifo_txn) gen2drv, int num);
      this.gen2drv = gen2drv;
      this.num     = num;
    endfunction

    task run();
      for (int i = 0; i < num; i++) begin
        fifo_txn tr = new();
        if (!tr.randomize())
          $fatal(1, "[GEN] randomize() failed");
        gen2drv.put(tr);
      end
    endtask
  endclass

  //--------------------------------------------------------------------
  // 3) DRIVER -- the robot arm: turns a recipe into real pin wiggles.
  //--------------------------------------------------------------------
  class fifo_driver;
    virtual fifo_if     vif;
    mailbox #(fifo_txn) gen2drv;

    function new(virtual fifo_if vif, mailbox #(fifo_txn) gen2drv);
      this.vif     = vif;
      this.gen2drv = gen2drv;
    endfunction

    // Hold reset low a few cycles, then release. Idle stimulus meanwhile.
    task reset();
      vif.drv_cb.rst_n <= 1'b0;
      vif.drv_cb.wr_en <= 1'b0;
      vif.drv_cb.rd_en <= 1'b0;
      vif.drv_cb.din   <= '0;
      repeat (3) @(vif.drv_cb);
      vif.drv_cb.rst_n <= 1'b1;
      @(vif.drv_cb);
    endtask

    // Apply one recipe per clock for `num` clocks, then idle to drain.
    task run(int num);
      fifo_txn tr;
      for (int i = 0; i < num; i++) begin
        gen2drv.get(tr);
        vif.drv_cb.wr_en <= tr.wr_en;
        vif.drv_cb.rd_en <= tr.rd_en;
        vif.drv_cb.din   <= tr.din;
        @(vif.drv_cb);
      end
      vif.drv_cb.wr_en <= 1'b0;
      vif.drv_cb.rd_en <= 1'b0;
      repeat (5) @(vif.drv_cb);
    endtask
  endclass

  //--------------------------------------------------------------------
  // 4) MONITOR -- the inspector: watches pins, records what happened.
  //    It NEVER drives anything. It fans each observation to two mailboxes.
  //--------------------------------------------------------------------
  class fifo_monitor;
    virtual fifo_if     vif;
    mailbox #(fifo_txn) mon2scb;
    mailbox #(fifo_txn) mon2cov;

    function new(virtual fifo_if vif,
                 mailbox #(fifo_txn) mon2scb,
                 mailbox #(fifo_txn) mon2cov);
      this.vif     = vif;
      this.mon2scb = mon2scb;
      this.mon2cov = mon2cov;
    endfunction

    task run();
      forever begin
        @(vif.mon_cb);
        if (vif.mon_cb.rst_n) begin           // ignore cycles during reset
          fifo_txn tr = new();
          tr.wr_en = vif.mon_cb.wr_en;
          tr.rd_en = vif.mon_cb.rd_en;
          tr.din   = vif.mon_cb.din;
          tr.dout  = vif.mon_cb.dout;
          tr.full  = vif.mon_cb.full;
          tr.empty = vif.mon_cb.empty;
          mon2scb.put(tr);
          mon2cov.put(tr.copy());
        end
      end
    endtask
  endclass

  //--------------------------------------------------------------------
  // 5) SCOREBOARD -- the judge with the answer key.
  //    Keeps its OWN independent model of the FIFO (a plain queue) and
  //    compares the DUT's dout against what the model says it should be.
  //--------------------------------------------------------------------
  class fifo_scoreboard;
    mailbox #(fifo_txn) mon2scb;
    bit [7:0] ref_q[$];      // the "golden" reference FIFO
    int checks;
    int errors;

    function new(mailbox #(fifo_txn) mon2scb);
      this.mon2scb = mon2scb;
    endfunction

    task run();
      fifo_txn tr;
      forever begin
        mon2scb.get(tr);

        // Check a read FIRST (it consumes the current head).
        if (tr.rd_en && !tr.empty) begin
          if (ref_q.size() == 0) begin
            $error("[SCB] DUT read a word but reference model is empty!");
            errors++;
          end else begin
            bit [7:0] exp = ref_q.pop_front();
            checks++;
            if (tr.dout !== exp) begin
              $error("[SCB] MISMATCH @%0t : expected %02h, got %02h",
                     $time, exp, tr.dout);
              errors++;
            end
          end
        end

        // Then account for a write (adds to the tail).
        if (tr.wr_en && !tr.full) begin
          ref_q.push_back(tr.din);
        end
      end
    endtask

    function void report();
      $display("======== SCOREBOARD REPORT ========");
      $display("  Reads checked : %0d", checks);
      $display("  Errors        : %0d", errors);
      $display("  Words left in reference model : %0d", ref_q.size());
      if (errors == 0) $display("  RESULT: PASS");
      else             $display("  RESULT: FAIL");
      $display("===================================");
    endfunction
  endclass

  //--------------------------------------------------------------------
  // 6) COVERAGE -- the wall checklist: which corner cases did we hit?
  //    Proves our random test actually exercised full/empty/simultaneous.
  //--------------------------------------------------------------------
  class fifo_coverage;
    mailbox #(fifo_txn) mon2cov;
    fifo_txn tr;

    covergroup cg;
      cp_wr:    coverpoint tr.wr_en;
      cp_rd:    coverpoint tr.rd_en;
      cp_full:  coverpoint tr.full;
      cp_empty: coverpoint tr.empty;

      // The interesting corners:
      x_wr_rd:    cross cp_wr,   cp_rd;    // did we ever read+write same cycle?
      x_full_wr:  cross cp_full, cp_wr;    // did we push against a full FIFO?
      x_empty_rd: cross cp_empty, cp_rd;   // did we pop from an empty FIFO?
    endgroup

    function new(mailbox #(fifo_txn) mon2cov);
      this.mon2cov = mon2cov;
      cg = new();
    endfunction

    task run();
      forever begin
        mon2cov.get(tr);
        cg.sample();
      end
    endtask

    function void report();
      $display("======== COVERAGE REPORT ========");
      $display("  Functional coverage : %0.2f %%", cg.get_inst_coverage());
      $display("=================================");
    endfunction
  endclass

  //--------------------------------------------------------------------
  // 7) ENVIRONMENT -- the factory floor: builds and connects everyone.
  //--------------------------------------------------------------------
  class fifo_env;
    virtual fifo_if vif;
    int             num;

    fifo_generator  gen;
    fifo_driver     drv;
    fifo_monitor    mon;
    fifo_scoreboard scb;
    fifo_coverage   cov;

    mailbox #(fifo_txn) gen2drv;
    mailbox #(fifo_txn) mon2scb;
    mailbox #(fifo_txn) mon2cov;

    function new(virtual fifo_if vif, int num = 300);
      this.vif = vif;
      this.num = num;

      gen2drv = new();
      mon2scb = new();
      mon2cov = new();

      gen = new(gen2drv, num);
      drv = new(vif, gen2drv);
      mon = new(vif, mon2scb, mon2cov);
      scb = new(mon2scb);
      cov = new(mon2cov);
    endfunction

    task run();
      // Passive components run forever in the background.
      fork
        mon.run();
        scb.run();
        cov.run();
      join_none

      drv.reset();

      // Active side: generate recipes and drive them, in lock-step.
      fork
        gen.run();
        drv.run(num);
      join

      #100;                 // let the last observations drain through
      scb.report();
      cov.report();
    endtask
  endclass

  //--------------------------------------------------------------------
  // 8) TEST -- the top-level intent: "run a constrained-random FIFO test".
  //--------------------------------------------------------------------
  class fifo_test;
    virtual fifo_if vif;
    fifo_env        env;

    function new(virtual fifo_if vif);
      this.vif = vif;
    endfunction

    task run();
      $display("[TEST] Starting constrained-random FIFO test ...");
      env = new(vif, 300);
      env.run();
      $display("[TEST] Finished.");
    endtask
  endclass

endpackage
