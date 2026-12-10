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

// Directed test: status flags of vectorial operations in MERGED slices.
// Lanes that hold no element of the operation's format must not add flags
// (exact operations must report no flags). Expected values are IEEE 754
// results with RNE rounding; NaN results are the RISC-V canonical NaN.
//
// Run from the repository root (Verilator 5):
//   $ verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style \
//     --top-module fpnew_simd_lane_flags_tb -Isrc/common_cells/include \
//     src/common_cells/src/cf_math_pkg.sv src/common_cells/src/lzc.sv \
//     src/common_cells/src/rr_arb_tree.sv $(sed -n 's/^  - //p' Bender.yml) \
//     tb/fpnew_simd_lane_flags_tb.sv
//   $ ./obj_dir/Vfpnew_simd_lane_flags_tb

module fpnew_simd_lane_flags_tb;

  localparam int unsigned W = 64;
  localparam int unsigned NUM_DUTS = 3;
  // DUT 0: all five FP formats, vectors, default implementation (DIVSQRT MERGED, THMULTI)
  // DUT 1: as DUT 0 with the ADDMUL group MERGED
  // DUT 2: FP32 and FP64 only, vectors, default implementation
  localparam int VEC = 0, VECM = 1, VECFD = 2;

  localparam fpnew_pkg::fpu_features_t FEAT_ALL = '{
    Width: W, EnableVectors: 1'b1, EnableNanBox: 1'b1, FpFmtMask: 5'b11111, IntFmtMask: 4'b1111
  };
  localparam fpnew_pkg::fpu_features_t FEAT_FD = '{
    Width: W, EnableVectors: 1'b1, EnableNanBox: 1'b1, FpFmtMask: 5'b11000, IntFmtMask: 4'b0011
  };
  localparam fpnew_pkg::fpu_implementation_t IMPL_MERGED = '{
    PipeRegs:   '{default: 0},
    UnitTypes:  '{'{default: fpnew_pkg::MERGED},   // ADDMUL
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
  logic                        vec_op;
  logic [NUM_DUTS-1:0]         in_valid, in_ready, out_valid;
  logic [NUM_DUTS-1:0][W-1:0]  result;
  fpnew_pkg::status_t [NUM_DUTS-1:0] status;

  for (genvar d = 0; d < NUM_DUTS; d++) begin : gen_dut
    fpnew_top #(
      .Features       ( d == VECFD ? FEAT_FD : FEAT_ALL ),
      .Implementation ( d == VECM ? IMPL_MERGED : fpnew_pkg::DEFAULT_NOREGS ),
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
      .vectorial_op_i ( vec_op        ),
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
                       input logic v, input logic [63:0] a, input logic [63:0] b, input logic [63:0] c,
                       input logic [63:0] exp_res, input logic [4:0] exp_flags, input string name);
    logic [63:0] res;
    logic [4:0]  flags;
    bit          sent, got;
    int          cycles;
    sent = 1'b0; got = 1'b0; cycles = 0;
    @(negedge clk);
    operands    = {c, b, a};
    op          = o;
    fmt         = f;
    vec_op      = v;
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
      $display("FAIL %s: result %016h flags %02h, expected %016h flags %02h", name, res, flags, exp_res, exp_flags);
    end else begin
      $display("ok   %s", name);
    end
  endtask

  initial begin
    in_valid = '0;
    operands = '0;
    op       = fpnew_pkg::ADD;
    fmt      = fpnew_pkg::FP32;
    vec_op   = 1'b0;
    repeat (4) @(negedge clk);
    rst_n = 1'b1;

    // Controls: flags of the elements themselves are kept
    check(VEC, fpnew_pkg::DIV, fpnew_pkg::FP32, 1'b0, 64'hffffffff40c00000, 64'hffffffff40000000, 64'h0000000000000000, 64'hffffffff40400000, 5'h00, "scalar FP32 6/2");
    check(VEC, fpnew_pkg::DIV, fpnew_pkg::FP32, 1'b1, 64'h000000003f800000, 64'h000000003f800000, 64'h0000000000000000, 64'h7fc000003f800000, 5'h10, "FP32 vec DIV {1,0}/{1,0}: NV from element 1");
    check(VEC, fpnew_pkg::DIV, fpnew_pkg::FP16, 1'b1, 64'h3c003c003c004600, 64'h3c003c003c004000, 64'h0000000000000000, 64'h3c003c003c004200, 5'h00, "FP16 vec DIV");
    check(VECFD, fpnew_pkg::DIV, fpnew_pkg::FP32, 1'b1, 64'h3f80000040c00000, 64'h4080000040000000, 64'h0000000000000000, 64'h3e80000040400000, 5'h00, "FP32 vec DIV, FP64+FP32 build");
    // Lanes without an element must not add flags
    check(VEC, fpnew_pkg::DIV, fpnew_pkg::FP32, 1'b1, 64'h3f8000003f800000, 64'h3f8000003f800000, 64'h0000000000000000, 64'h3f8000003f800000, 5'h00, "FP32 vec DIV {1,1}/{1,1}");
    check(VEC, fpnew_pkg::DIV, fpnew_pkg::FP32, 1'b1, 64'h3f80000040c00000, 64'h4080000040000000, 64'h0000000000000000, 64'h3e80000040400000, 5'h00, "FP32 vec DIV {6,1}/{2,4}");
    check(VEC, fpnew_pkg::DIV, fpnew_pkg::FP32, 1'b1, 64'h3f8000003f800000, 64'h4040000040400000, 64'h0000000000000000, 64'h3eaaaaab3eaaaaab, 5'h01, "FP32 vec DIV {1,1}/{3,3}: NX only");
    check(VEC, fpnew_pkg::DIV, fpnew_pkg::FP32, 1'b1, 64'h3f8000003f800000, 64'h3f80000000000000, 64'h0000000000000000, 64'h3f8000007f800000, 5'h08, "FP32 vec DIV {1,1}/{0,1}: DZ only");
    check(VEC, fpnew_pkg::DIV, fpnew_pkg::FP64, 1'b1, 64'h4018000000000000, 64'h4000000000000000, 64'h0000000000000000, 64'h4008000000000000, 5'h00, "FP64 vec DIV 6/2");
    check(VECFD, fpnew_pkg::DIV, fpnew_pkg::FP64, 1'b1, 64'h3ff0000000000000, 64'h3ff0000000000000, 64'h0000000000000000, 64'h3ff0000000000000, 5'h00, "FP64 vec DIV 1/1, FP64+FP32 build");
    check(VECFD, fpnew_pkg::DIV, fpnew_pkg::FP64, 1'b1, 64'h4018000000000000, 64'h4000000000000000, 64'h0000000000000000, 64'h4008000000000000, 5'h00, "FP64 vec DIV 6/2, FP64+FP32 build");
    check(VECM, fpnew_pkg::MUL, fpnew_pkg::FP32, 1'b1, 64'h3f8000003f800000, 64'h3f8000003f800000, 64'h3f8000003f800000, 64'h3f8000003f800000, 5'h00, "FP32 vec MUL 1x1, ADDMUL MERGED");
    check(VECM, fpnew_pkg::FMADD, fpnew_pkg::FP32, 1'b1, 64'h3f8000003f800000, 64'h3f8000003f800000, 64'h3f8000003f800000, 64'h4000000040000000, 5'h00, "FP32 vec FMADD 1x1+1, ADDMUL MERGED");
    check(VECM, fpnew_pkg::ADD, fpnew_pkg::FP32, 1'b1, 64'h3f8000003f800000, 64'h3f8000003f800000, 64'h3f8000003f800000, 64'h4000000040000000, 5'h00, "FP32 vec ADD 1+1, ADDMUL MERGED");
    check(VECM, fpnew_pkg::MUL, fpnew_pkg::FP16, 1'b1, 64'h3c003c003c003c00, 64'h3c003c003c003c00, 64'h3c003c003c003c00, 64'h3c003c003c003c00, 5'h00, "FP16 vec MUL 1x1, ADDMUL MERGED");
    check(VECM, fpnew_pkg::MUL, fpnew_pkg::FP16ALT, 1'b1, 64'h3f803f803f803f80, 64'h3f803f803f803f80, 64'h3f803f803f803f80, 64'h3f803f803f803f80, 5'h00, "FP16ALT vec MUL 1x1, ADDMUL MERGED");
    check(VECM, fpnew_pkg::MUL, fpnew_pkg::FP64, 1'b1, 64'h3ff0000000000000, 64'h3ff0000000000000, 64'h3ff0000000000000, 64'h3ff0000000000000, 5'h00, "FP64 vec MUL 1x1, ADDMUL MERGED");
    check(VECM, fpnew_pkg::MUL, fpnew_pkg::FP32, 1'b1, 64'h7f7fffff3f800000, 64'h7f7fffff3f800000, 64'h0000000000000000, 64'h7f8000003f800000, 5'h05, "FP32 vec MUL {1,max}x{1,max}: OF|NX of element 1 only");

    $display("%0d checks, %0d failed", checks, errors);
    if (errors != 0) $fatal(1, "FAILED");
    $finish;
  end

endmodule
