// ASAP7-specific clock gating cell for ibex (SLVT variant)
// Directly instantiates ICGx1_ASAP7_75t_SL to avoid unmapped latch issues in Yosys.
// Used by both asap7/ (standard frontside) and asap7_bspdn/ (BPR6L 6-track) flows.

(* blackbox *)
module ICGx1_ASAP7_75t_SL (
  input  CLK,
  input  ENA,
  input  SE,
  output GCLK
);
endmodule

module prim_clock_gating (
  input  clk_i,
  input  en_i,
  input  test_en_i,
  output clk_o
);

  ICGx1_ASAP7_75t_SL u_icg (
    .CLK  (clk_i),
    .ENA  (en_i),
    .SE   (test_en_i),
    .GCLK (clk_o)
  );

endmodule
