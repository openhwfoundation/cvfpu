// Copyright 2026 Nathan Chandrasekar
//
// Copyright and related rights are licensed under the Solderpad Hardware
// License, Version 0.51 (the "License"); you may not use this file except in
// compliance with the License. You may obtain a copy of the License at
// http://solderpad.org/licenses/SHL-0.51. Unless required by applicable law
// or agreed to in writing, software, hardware and materials distributed under
// this License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR
// CONDITIONS OF ANY KIND, either express or implied. See the License for the
// specific language governing permissions and limitations under the License.
//
// SPDX-License-Identifier: SHL-0.51
//
// Written with ChipLab's AI agents.

// Directed test: scalar DIV/SQRT (THMULTI) with Features.EnableNanBox = 0.
// The bits above a narrow operand must be ignored, as for the other operation
// groups. With EnableNanBox = 1 an operand that is not NaN-boxed must still be
// treated as the canonical NaN. Expected values are IEEE 754 results with RNE.
//
// Run from the repository root (Verilator 5):
//   $ verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style \
//     --top-module fpnew_nanbox_off_divsqrt_tb -Isrc/common_cells/include \
//     src/common_cells/src/cf_math_pkg.sv src/common_cells/src/lzc.sv \
//     src/common_cells/src/rr_arb_tree.sv $(sed -n 's/^  - //p' Bender.yml) \
//     tb/fpnew_nanbox_off_divsqrt_tb.sv
//   $ ./obj_dir/Vfpnew_nanbox_off_divsqrt_tb

module fpnew_nanbox_off_divsqrt_tb;

  localparam int unsigned W = 64;
  localparam int unsigned NUM_DUTS = 3;
  // DUT 0: all five FP formats, EnableNanBox = 0, no pipeline registers
  // DUT 1: as DUT 0 with two input pipeline registers in DIVSQRT (PipeConfig BEFORE)
  // DUT 2: all five FP formats, EnableNanBox = 1
  localparam int NOBOX = 0, NOBOX_REGS = 1, BOX = 2;

  localparam fpnew_pkg::fpu_features_t FEAT_NOBOX = '{
    Width: W, EnableVectors: 1'b0, EnableNanBox: 1'b0, FpFmtMask: 5'b11111, IntFmtMask: 4'b1111
  };
  localparam fpnew_pkg::fpu_features_t FEAT_BOX = '{
    Width: W, EnableVectors: 1'b0, EnableNanBox: 1'b1, FpFmtMask: 5'b11111, IntFmtMask: 4'b1111
  };
  localparam fpnew_pkg::fpu_implementation_t IMPL_REGS = '{
    PipeRegs:   '{'{default: 0}, '{default: 2}, '{default: 0}, '{default: 0}},
    UnitTypes:  '{'{default: fpnew_pkg::PARALLEL}, // ADDMUL
                  '{default: fpnew_pkg::MERGED},   // DIVSQRT
                  '{default: fpnew_pkg::PARALLEL}, // NONCOMP
                  '{default: fpnew_pkg::MERGED}},  // CONV
    PipeConfig: fpnew_pkg::BEFORE
  };

  logic clk = 1'b0;
  logic rst_n = 1'b0;
  always #5 clk = ~clk;

  logic [2:0][W-1:0]           operands;
  fpnew_pkg::operation_e       op;
  fpnew_pkg::fp_format_e       fmt;
  logic [NUM_DUTS-1:0]         in_valid, in_ready, out_valid;
  logic [NUM_DUTS-1:0][W-1:0]  result;
  fpnew_pkg::status_t [NUM_DUTS-1:0] status;

  for (genvar d = 0; d < NUM_DUTS; d++) begin : gen_dut
    fpnew_top #(
      .Features       ( d == BOX ? FEAT_BOX : FEAT_NOBOX ),
      .Implementation ( d == NOBOX_REGS ? IMPL_REGS : fpnew_pkg::DEFAULT_NOREGS ),
      .DivSqrtSel     ( fpnew_pkg::THMULTI )
    ) i_fpnew (
      .clk_i          ( clk           ),
      .rst_ni         ( rst_n         ),
      .operands_i     ( operands      ),
      .rnd_mode_i     ( fpnew_pkg::RNE ),
      .op_i           ( op            ),
      .op_mod_i       ( 1'b0          ),
      .src_fmt_i      ( fmt           ),
      .dst_fmt_i      ( fmt           ),
      .int_fmt_i      ( fpnew_pkg::INT32 ),
      .vectorial_op_i ( 1'b0          ),
      .tag_i          ( 1'b0          ),
      .simd_mask_i    ( '1            ),
      .in_valid_i     ( in_valid[d]   ),
      .in_ready_o     ( in_ready[d]   ),
      .flush_i        ( 1'b0          ),
      .result_o       ( result[d]     ),
      .status_o       ( status[d]     ),
      .tag_o          (               ),
      .out_valid_o    ( out_valid[d]  ),
      .out_ready_i    ( 1'b1          ),
      .busy_o         (               ),
      .early_valid_o  (               )
    );
  end

  int unsigned errors = 0;
  int unsigned checks = 0;

  // Inputs change on the falling edge; handshakes are sampled just after it.
  task automatic check(input int d, input fpnew_pkg::operation_e o, input fpnew_pkg::fp_format_e f,
                       input logic [63:0] a, input logic [63:0] b,
                       input logic [63:0] exp_res, input logic [4:0] exp_flags, input string name);
    logic [63:0] res;
    logic [4:0]  flags;
    bit          sent, got;
    int          cycles;
    sent = 1'b0; got = 1'b0; cycles = 0;
    @(negedge clk);
    operands    = {64'h0, b, a};
    op          = o;
    fmt         = f;
    in_valid    = '0;
    in_valid[d] = 1'b1;
    while (!got) begin
      #1;
      if (out_valid[d]) begin
        res   = result[d];
        flags = status[d];
        got   = 1'b1;
      end
      if (in_valid[d] && in_ready[d]) sent = 1'b1;
      @(negedge clk);
      if (sent) in_valid[d] = 1'b0;
      if (++cycles > 1000) $fatal(1, "timeout: %s", name);
    end
    checks++;
    if (res !== exp_res || flags !== exp_flags) begin
      errors++;
      $display("FAIL dut %0d %s: result %016h flags %02h, expected %016h flags %02h",
               d, name, res, flags, exp_res, exp_flags);
    end else begin
      $display("ok   dut %0d %s", d, name);
    end
  endtask

  initial begin
    in_valid = '0;
    operands = '0;
    op       = fpnew_pkg::ADD;
    fmt      = fpnew_pkg::FP32;
    repeat (4) @(negedge clk);
    rst_n = 1'b1;

    // Controls
    check(BOX, fpnew_pkg::DIV, fpnew_pkg::FP32, 64'hffffffff40c00000, 64'hffffffff40000000, 64'hffffffff40400000, 5'h00, "NaN-box check on: FP32 DIV 6/2, boxed");
    check(BOX, fpnew_pkg::DIV, fpnew_pkg::FP32, 64'h0000000040c00000, 64'hffffffff40000000, 64'hffffffff7fc00000, 5'h00, "NaN-box check on: FP32 DIV, unboxed dividend is the canonical NaN");
    check(BOX, fpnew_pkg::SQRT, fpnew_pkg::FP16, 64'h0000000000004400, 64'h0000000000004400, 64'hffffffffffff7e00, 5'h00, "NaN-box check on: FP16 SQRT, unboxed operand is the canonical NaN");
    for (int d = NOBOX; d <= NOBOX_REGS; d++) begin
      check(d, fpnew_pkg::DIV, fpnew_pkg::FP32, 64'hffffffff40c00000, 64'hffffffff40000000, 64'hffffffff40400000, 5'h00, "FP32 DIV 6/2, upper bits all ones");
      check(d, fpnew_pkg::DIV, fpnew_pkg::FP64, 64'h4018000000000000, 64'h4000000000000000, 64'h4008000000000000, 5'h00, "FP64 DIV 6/2");
      check(d, fpnew_pkg::MUL, fpnew_pkg::FP32, 64'h0000000040c00000, 64'h0000000040000000, 64'hffffffff41400000, 5'h00, "FP32 MUL 6x2, upper bits zero");
    end

    // EnableNanBox = 0: the bits above the operand are ignored
    for (int d = NOBOX; d <= NOBOX_REGS; d++) begin
      check(d, fpnew_pkg::DIV, fpnew_pkg::FP32, 64'h0000000040c00000, 64'h0000000040000000, 64'hffffffff40400000, 5'h00, "FP32 DIV 6/2, upper bits zero");
      check(d, fpnew_pkg::DIV, fpnew_pkg::FP32, 64'hdeadbeef40c00000, 64'h1234567840000000, 64'hffffffff40400000, 5'h00, "FP32 DIV 6/2, arbitrary upper bits");
      check(d, fpnew_pkg::DIV, fpnew_pkg::FP32, 64'hffffffff40c00000, 64'h0000000040000000, 64'hffffffff40400000, 5'h00, "FP32 DIV 6/2, divisor upper bits zero");
      check(d, fpnew_pkg::SQRT, fpnew_pkg::FP32, 64'h0000000040800000, 64'h0000000040800000, 64'hffffffff40000000, 5'h00, "FP32 SQRT 4, upper bits zero");
      check(d, fpnew_pkg::DIV, fpnew_pkg::FP16, 64'h0000000000004600, 64'h0000000000004000, 64'hffffffffffff4200, 5'h00, "FP16 DIV 6/2, upper bits zero");
      check(d, fpnew_pkg::SQRT, fpnew_pkg::FP16, 64'h0000000000004400, 64'h0000000000004400, 64'hffffffffffff4000, 5'h00, "FP16 SQRT 4, upper bits zero");
      check(d, fpnew_pkg::DIV, fpnew_pkg::FP16ALT, 64'h00000000000040c0, 64'h0000000000004000, 64'hffffffffffff4040, 5'h00, "FP16ALT DIV 6/2, upper bits zero");
      check(d, fpnew_pkg::DIV, fpnew_pkg::FP32, 64'h14d9ea9f7a000001, 64'h0dd3a45cfa000001, 64'hffffffffbf800000, 5'h00, "FP32 DIV x/-x, arbitrary upper bits");
    end

    $display("%0d checks, %0d failed", checks, errors);
    if (errors != 0) $fatal(1, "FAILED");
    $finish;
  end

endmodule
