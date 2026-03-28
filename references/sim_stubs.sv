// sim_stubs.sv — Behavioral simulation models for Lattice ECP5 primitives
// Include this file in Verilator builds (without -DSYNTHESIS)
// Do NOT include in Yosys synthesis flows

`default_nettype none

// ============================================================
// EHXPLLL — PLL
// Simplified model: CLKOP = CLKI * CLKFB_DIV / CLKOP_DIV
// For simulation, just passes clock through with LOCK=1 after reset
// ============================================================
module ecp5_pll_stub #(
  parameter real DIVIDE = 1.0
) (
  input  wire CLKI,
  output wire CLKOP,
  output wire LOCK
);
  // Simple pass-through; LOCK asserts after a few cycles
  reg [3:0] lock_ctr = 0;
  reg       lock_r   = 0;

  always_ff @(posedge CLKI) begin
    if (!lock_r) begin
      lock_ctr <= lock_ctr + 1;
      if (lock_ctr == 4'hF) lock_r <= 1'b1;
    end
  end

  assign CLKOP = CLKI;
  assign LOCK  = lock_r;
endmodule

// ============================================================
// EHXPLLL full port stub (for when you instantiate it directly)
// Tie off unused ports, forward the ones you care about
// ============================================================
module EHXPLLL #(
  parameter PLLRST_ENA         = "DISABLED",
  parameter INTFB_WAKE         = "DISABLED",
  parameter STDBY_ENABLE       = "DISABLED",
  parameter DPHASE_SOURCE      = "DISABLED",
  parameter OUTDIVIDER_MUXA    = "DIVA",
  parameter OUTDIVIDER_MUXB    = "DIVB",
  parameter CLKOS_ENABLE       = "DISABLED",
  parameter CLKOS2_ENABLE      = "DISABLED",
  parameter CLKOS3_ENABLE      = "DISABLED",
  parameter CLKOP_ENABLE       = "ENABLED",
  parameter CLKFB_DIV          = 1,
  parameter CLKOP_DIV          = 8,
  parameter CLKOP_CPHASE       = 0,
  parameter CLKOP_FPHASE       = 0,
  parameter CLKOS_DIV          = 1,
  parameter CLKOS_CPHASE       = 0,
  parameter CLKOS_FPHASE       = 0,
  parameter CLKOS2_DIV         = 1,
  parameter CLKOS2_CPHASE      = 0,
  parameter CLKOS2_FPHASE      = 0,
  parameter CLKOS3_DIV         = 1,
  parameter CLKOS3_CPHASE      = 0,
  parameter CLKOS3_FPHASE      = 0,
  parameter FEEDBK_PATH        = "CLKOP",
  parameter CLKOP_TRIM_POL     = "RISING",
  parameter CLKOP_TRIM_DELAY   = 0,
  parameter CLKOS_TRIM_POL     = "RISING",
  parameter CLKOS_TRIM_DELAY   = 0,
  parameter CLKOS2_TRIM_POL    = "RISING",
  parameter CLKOS3_TRIM_POL    = "RISING",
  parameter PLL_LOCK_MODE      = 0,
  parameter PLL_LOCK_DELAY     = 200,
  parameter REFIN_RESET        = "DISABLED",
  parameter SYNC_ENABLE        = "DISABLED",
  parameter INT_LOCK_STICKY    = "1",
  parameter MFG_ENABLE_FILTEROPAMP = "1",
  parameter MFG_GMCREF_SEL     = "2"
) (
  input  wire CLKI,
  input  wire CLKFB,
  input  wire PHASESEL0, PHASESEL1,
  input  wire PHASEDIR, PHASESTEP, PHASELOADREG,
  input  wire STDBY, PLLWAKESYNC, RST,
  input  wire ENCLKOP, ENCLKOS, ENCLKOS2, ENCLKOS3,
  output wire CLKOP, CLKOS, CLKOS2, CLKOS3,
  output wire LOCK,
  output wire INTLOCK,
  output wire REFCLK, CLKINTFB
);
  reg [7:0] lock_ctr = 0;
  reg       lock_r   = 0;

  always_ff @(posedge CLKI or posedge RST) begin
    if (RST) begin
      lock_ctr <= 0;
      lock_r   <= 0;
    end else if (!lock_r) begin
      lock_ctr <= lock_ctr + 1;
      if (&lock_ctr) lock_r <= 1'b1;
    end
  end

  assign CLKOP    = CLKI;
  assign CLKOS    = CLKI;
  assign CLKOS2   = CLKI;
  assign CLKOS3   = CLKI;
  assign LOCK     = lock_r;
  assign INTLOCK  = lock_r;
  assign REFCLK   = CLKI;
  assign CLKINTFB = CLKI;
endmodule

// ============================================================
// DCCA — Clock distribution / CE buffer
// Transparent in simulation
// ============================================================
module DCCA (
  input  wire CLKI,
  input  wire CE,
  output wire CLKO
);
  assign CLKO = CLKI;
endmodule

// ============================================================
// CLKDIVF — Clock divider (integer)
// ============================================================
module CLKDIVF #(
  parameter DIV = "2.0"
) (
  input  wire CLKI,
  input  wire RST,
  input  wire ALIGNWD,
  output wire CDIVX
);
  // Only DIV="2.0" modeled here; extend as needed
  reg div_r = 0;
  always_ff @(posedge CLKI or posedge RST)
    if (RST) div_r <= 0;
    else     div_r <= ~div_r;
  assign CDIVX = div_r;
endmodule

// ============================================================
// ODDRX1F — DDR output register
// ============================================================
module ODDRX1F (
  input  wire D0,    // Rise data
  input  wire D1,    // Fall data
  input  wire SCLK,
  input  wire RST,
  output wire Q
);
  reg q_rise, q_fall;
  always_ff @(posedge SCLK or posedge RST)
    if (RST) q_rise <= 1'b0;
    else     q_rise <= D0;
  always_ff @(negedge SCLK or posedge RST)
    if (RST) q_fall <= 1'b0;
    else     q_fall <= D1;
  assign Q = SCLK ? q_rise : q_fall;
endmodule

// ============================================================
// IDDRX1F — DDR input register
// ============================================================
module IDDRX1F (
  input  wire D,
  input  wire SCLK,
  input  wire RST,
  output wire Q0,   // Rise capture
  output wire Q1    // Fall capture
);
  reg q0_r, q1_r;
  always_ff @(posedge SCLK or posedge RST)
    if (RST) q0_r <= 1'b0;
    else     q0_r <= D;
  always_ff @(negedge SCLK or posedge RST)
    if (RST) q1_r <= 1'b0;
    else     q1_r <= D;
  assign Q0 = q0_r;
  assign Q1 = q1_r;
endmodule

// ============================================================
// BB — Bidirectional I/O buffer
// Verilator note: requires --tri or avoid tristate in internal logic
// ============================================================
module BB (
  input  wire I,   // Output data (to pin)
  input  wire T,   // Tristate enable (1 = input mode / high-Z)
  output wire O,   // Input data (from pin)
  inout  wire B    // Bidirectional pin
);
  assign B = T ? 1'bz : I;
  assign O = B;
endmodule

// ============================================================
// OB — Output buffer
// ============================================================
module OB (
  input  wire I,
  output wire O
);
  assign O = I;
endmodule

// ============================================================
// IB — Input buffer
// ============================================================
module IB (
  input  wire I,
  output wire O
);
  assign O = I;
endmodule

// ============================================================
// TRELLIS_DPR16X4 — 16x4 Distributed Dual-Port RAM
// ============================================================
module TRELLIS_DPR16X4 #(
  parameter INITVAL = "0x0000000000000000"
) (
  input  wire       WCK,
  input  wire       WRE,
  input  wire [3:0] WAD,
  input  wire [3:0] RAD,
  input  wire [3:0] DI,
  output wire [3:0] DO
);
  reg [3:0] mem [0:15];
  integer i;
  initial for (i = 0; i < 16; i++) mem[i] = 4'h0;

  always_ff @(posedge WCK)
    if (WRE) mem[WAD] <= DI;

  assign DO = mem[RAD];
endmodule

// ============================================================
// TRELLIS_FF — Primitive flip-flop (used by Yosys mapping)
// Only needed if you reference it directly
// ============================================================
module TRELLIS_FF #(
  parameter GSR        = "ENABLED",
  parameter TERMMODE   = "N/A",
  parameter SRMODE     = "ASYNC",
  parameter CLKMUX     = "CLK",
  parameter CEMUX      = "CE",
  parameter LSRMUX     = "LSR",
  parameter REGSET     = "RESET"
) (
  input  wire CLK,
  input  wire CE,
  input  wire LSR,
  input  wire DI,
  output reg  Q
);
  initial Q = (REGSET == "SET") ? 1'b1 : 1'b0;
  always_ff @(posedge CLK)
    if (LSR)      Q <= (REGSET == "SET") ? 1'b1 : 1'b0;
    else if (CE)  Q <= DI;
endmodule

// ============================================================
// MULT18X18D — 18x18 Signed Multiplier with configurable pipeline
// This stub models the most common 4-stage configuration.
// Adjust stage count in your wrapper to match synthesis parameters.
// ============================================================
module MULT18X18D #(
  parameter REG_INPUTA_CLK   = "NONE",
  parameter REG_INPUTA_CE    = "CE0",
  parameter REG_INPUTA_RST   = "RST0",
  parameter REG_INPUTB_CLK   = "NONE",
  parameter REG_INPUTB_CE    = "CE0",
  parameter REG_INPUTB_RST   = "RST0",
  parameter REG_INPUTC_CLK   = "NONE",
  parameter REG_INPUTC_CE    = "CE0",
  parameter REG_INPUTC_RST   = "RST0",
  parameter REG_PIPELINE_CLK = "NONE",
  parameter REG_PIPELINE_CE  = "CE0",
  parameter REG_PIPELINE_RST = "RST0",
  parameter REG_OUTPUT_CLK   = "NONE",
  parameter REG_OUTPUT_CE    = "CE0",
  parameter REG_OUTPUT_RST   = "RST0",
  parameter CLK0_DIV         = "ENABLED",
  parameter CLK1_DIV         = "ENABLED",
  parameter CLK2_DIV         = "ENABLED",
  parameter CLK3_DIV         = "ENABLED",
  parameter HIGHSPEED_CLK    = "NONE",
  parameter GSR              = "ENABLED",
  parameter SOURCEB_MODE     = "B_SHIFT",
  parameter MULT_BYPASS      = "DISABLED",
  parameter RESETMODE        = "SYNC",
  parameter CAS_MATCH_REG    = "FALSE"
) (
  input  wire CLK0, CLK1, CLK2, CLK3,
  input  wire CE0,  CE1,  CE2,  CE3,
  input  wire RST0, RST1, RST2, RST3,
  input  wire A17, A16, A15, A14, A13, A12, A11, A10,
  input  wire A9,  A8,  A7,  A6,  A5,  A4,  A3,  A2,  A1,  A0,
  input  wire B17, B16, B15, B14, B13, B12, B11, B10,
  input  wire B9,  B8,  B7,  B6,  B5,  B4,  B3,  B2,  B1,  B0,
  input  wire C17, C16, C15, C14, C13, C12, C11, C10,
  input  wire C9,  C8,  C7,  C6,  C5,  C4,  C3,  C2,  C1,  C0,
  output wire P35, P34, P33, P32, P31, P30, P29, P28,
  output wire P27, P26, P25, P24, P23, P22, P21, P20,
  output wire P19, P18, P17, P16, P15, P14, P13, P12,
  output wire P11, P10, P9,  P8,  P7,  P6,  P5,  P4,
  output wire P3,  P2,  P1,  P0,
  output wire SIGNEDA, SIGNEDB, SOUTSIGNED,
  output wire SOUT35, SOUT34, SOUT33, SOUT32, SOUT31, SOUT30, SOUT29, SOUT28,
  output wire SOUT27, SOUT26, SOUT25, SOUT24, SOUT23, SOUT22, SOUT21, SOUT20,
  output wire SOUT19, SOUT18, SOUT17, SOUT16, SOUT15, SOUT14, SOUT13, SOUT12,
  output wire SOUT11, SOUT10, SOUT9,  SOUT8,  SOUT7,  SOUT6,  SOUT5,  SOUT4,
  output wire SOUT3,  SOUT2,  SOUT1,  SOUT0
);
  // Reconstruct buses
  wire signed [17:0] A_in = {A17,A16,A15,A14,A13,A12,A11,A10,A9,A8,A7,A6,A5,A4,A3,A2,A1,A0};
  wire signed [17:0] B_in = {B17,B16,B15,B14,B13,B12,B11,B10,B9,B8,B7,B6,B5,B4,B3,B2,B1,B0};

  // Determine active clock (use CLK0 as primary — matches most instantiations)
  wire active_clk = CLK0;
  wire active_rst = RST0;

  // Model pipeline: number of stages active
  // Simplified: always 4-stage if all REG_*_CLK != "NONE"; detect via synthesis param
  // For simulation accuracy, match the stage count to your synthesis parameters.
  // Default: 2-stage (input + output) — most common useful configuration
  reg signed [17:0] a_r = '0, b_r = '0;
  reg signed [35:0] pipe_r = '0, p_r = '0;

  always_ff @(posedge active_clk) begin
    if (active_rst) begin
      a_r <= '0; b_r <= '0; pipe_r <= '0; p_r <= '0;
    end else begin
      a_r    <= A_in;
      b_r    <= B_in;
      pipe_r <= a_r * b_r;
      p_r    <= pipe_r;
    end
  end

  // Route output bits
  assign {P35,P34,P33,P32,P31,P30,P29,P28,P27,P26,P25,P24,
          P23,P22,P21,P20,P19,P18,P17,P16,P15,P14,P13,P12,
          P11,P10,P9,P8,P7,P6,P5,P4,P3,P2,P1,P0} = p_r;

  // Cascade outputs (pass product for ALU54B)
  assign {SOUT35,SOUT34,SOUT33,SOUT32,SOUT31,SOUT30,SOUT29,SOUT28,
          SOUT27,SOUT26,SOUT25,SOUT24,SOUT23,SOUT22,SOUT21,SOUT20,
          SOUT19,SOUT18,SOUT17,SOUT16,SOUT15,SOUT14,SOUT13,SOUT12,
          SOUT11,SOUT10,SOUT9,SOUT8,SOUT7,SOUT6,SOUT5,SOUT4,
          SOUT3,SOUT2,SOUT1,SOUT0} = p_r;

  assign SIGNEDA    = A17;  // MSB = sign bit
  assign SIGNEDB    = B17;
  assign SOUTSIGNED = p_r[35];
endmodule

// ============================================================
// PDPW16KD — Pseudo Dual-Port Wide RAM (512 x 36 SDP mode)
// Write port: 36-bit wide (32 data + 4 parity)
// Read port: configurable 9/18/36 bit
// ============================================================
module PDPW16KD #(
  parameter DATA_WIDTH_W = 36,
  parameter DATA_WIDTH_R = 36,
  parameter REGMODE      = "NOREG",
  parameter RESETMODE    = "SYNC",
  parameter ASYNC_RESET_RELEASE = "SYNC",
  parameter GSR          = "ENABLED",
  parameter INIT_DATA    = "STATIC",
  parameter CLKWMUX      = "CLKW",
  parameter CLKRMUX      = "CLKR",
  parameter CSDECODE_W   = "0b000",
  parameter CSDECODE_R   = "0b000"
) (
  // Write port (no WEW in Yosys model; CEW acts as write enable)
  input  wire       CLKW,
  input  wire       CEW,
  input  wire       CSW0, CSW1, CSW2,
  input  wire       ADW8, ADW7, ADW6, ADW5, ADW4, ADW3, ADW2, ADW1, ADW0,
  input  wire       BE3, BE2, BE1, BE0, // byte enables
  input  wire       DI35, DI34, DI33, DI32, // parity
  input  wire       DI31, DI30, DI29, DI28, DI27, DI26, DI25, DI24,
  input  wire       DI23, DI22, DI21, DI20, DI19, DI18, DI17, DI16,
  input  wire       DI15, DI14, DI13, DI12, DI11, DI10, DI9,  DI8,
  input  wire       DI7,  DI6,  DI5,  DI4,  DI3,  DI2,  DI1,  DI0,
  // Read port (single RST shared between ports)
  input  wire       CLKR,
  input  wire       CER,
  input  wire       OCER,
  input  wire       RST,
  input  wire       CSR0, CSR1, CSR2,
  input  wire       ADR13, ADR12, ADR11, ADR10,
  input  wire       ADR9,  ADR8,  ADR7,  ADR6,
  input  wire       ADR5,  ADR4,  ADR3,  ADR2, ADR1, ADR0,
  output wire       DO35, DO34, DO33, DO32, // parity outputs (36-bit read)
  output wire       DO31, DO30, DO29, DO28, DO27, DO26, DO25, DO24,
  output wire       DO23, DO22, DO21, DO20, DO19, DO18,
  output wire       DO17, DO16,
  output wire       DO15, DO14, DO13, DO12, DO11, DO10, DO9,  DO8,
  output wire       DO7,  DO6,  DO5,  DO4,  DO3,  DO2,  DO1,  DO0
);
  // 512-entry x 36-bit behavioral model (32 data + 4 parity)
  reg [35:0] mem [0:511];
  integer i;
  initial for (i = 0; i < 512; i++) mem[i] = 36'h0;

  wire [8:0]  waddr = {ADW8,ADW7,ADW6,ADW5,ADW4,ADW3,ADW2,ADW1,ADW0};
  wire [35:0] wdata = {DI35,DI34,DI33,DI32,
                       DI31,DI30,DI29,DI28,DI27,DI26,DI25,DI24,
                       DI23,DI22,DI21,DI20,DI19,DI18,DI17,DI16,
                       DI15,DI14,DI13,DI12,DI11,DI10,DI9,DI8,
                       DI7,DI6,DI5,DI4,DI3,DI2,DI1,DI0};

  // CEW is the write enable; byte enables gate individual byte lanes
  always_ff @(posedge CLKW)
    if (CEW) begin
      if (BE0) mem[waddr][ 8: 0] <= wdata[ 8: 0];
      if (BE1) mem[waddr][17: 9] <= wdata[17: 9];
      if (BE2) mem[waddr][26:18] <= wdata[26:18];
      if (BE3) mem[waddr][35:27] <= wdata[35:27];
    end

  // Read port address mapping depends on DATA_WIDTH_R:
  //   36-bit: ADR13:ADR5 = 9-bit address (512 entries)
  //   18-bit: ADR13:ADR4 = 10-bit address (1024 entries)
  //    9-bit: ADR13:ADR3 = 11-bit address (2048 entries)
  reg [35:0] dout_r = '0;

  generate
    if (DATA_WIDTH_R == 36) begin : gen_read_36
      wire [8:0] raddr_36 = {ADR13,ADR12,ADR11,ADR10,ADR9,ADR8,ADR7,ADR6,ADR5};
      always_ff @(posedge CLKR)
        if (CER) dout_r <= mem[raddr_36];
    end else begin : gen_read_18
      wire [9:0] raddr_18 = {ADR13,ADR12,ADR11,ADR10,ADR9,ADR8,ADR7,ADR6,ADR5,ADR4};
      always_ff @(posedge CLKR)
        if (CER) dout_r[17:0] <= raddr_18[0] ? mem[raddr_18[9:1]][35:18]
                                              : mem[raddr_18[9:1]][17:0];
    end
  endgenerate

  assign {DO35,DO34,DO33,DO32,
          DO31,DO30,DO29,DO28,DO27,DO26,DO25,DO24,
          DO23,DO22,DO21,DO20,DO19,DO18,
          DO17,DO16,
          DO15,DO14,DO13,DO12,DO11,DO10,DO9,DO8,
          DO7,DO6,DO5,DO4,DO3,DO2,DO1,DO0} = dout_r;
endmodule

`default_nettype wire
