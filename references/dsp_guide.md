# ECP5 DSP Guide: MULT18X18D and ALU54B

## Physical DSP Tile

Each DSP tile on the ECP5 contains:
- 1x MULT18X18D: 18x18 signed multiplier, 36-bit output, 4 configurable pipeline stages
- 1x ALU54B: 54-bit ALU/accumulator, fed from the MULT18X18D via cascade SOUT bus

On ECP5-25K: 28 MULT18X18D + 14 ALU54B (2 MULTs per ALU tile).

**Yosys note**: MULT18X18D is fully supported. ALU54B has limited support in nextpnr — cascade
connections and manual placement may be needed. MULT9X9D (Diamond only) is not supported.

---

## MULT18X18D Pipeline Stages

```
  A[17:0] ──┬──[ REG_INPUTA ]──┐
             │                  ├──[ MULTIPLY ]──[ REG_PIPELINE ]──[ REG_OUTPUT ]──> P[35:0]
  B[17:0] ──┴──[ REG_INPUTB ]──┘
  C[17:0] ──────────────────────────────────────────────────────────────────────────> ALU54B
```

| Stage         | Parameter         | Adds 1 cycle when set to CLK0..CLK3 |
|--------------|------------------|-------------------------------------|
| Input A      | REG_INPUTA_CLK   | Registers A operand                  |
| Input B      | REG_INPUTB_CLK   | Registers B operand                  |
| Input C      | REG_INPUTC_CLK   | Registers C (ALU addend)             |
| Pipeline     | REG_PIPELINE_CLK | Internal pipeline after multiply     |
| Output       | REG_OUTPUT_CLK   | Registers product P                  |

Total latency = number of stages set to non-"NONE".

Common configurations:
- **Combinational**: all "NONE", MULT_BYPASS="ENABLED" → 0 cycles
- **1-stage output**: only REG_OUTPUT_CLK="CLK0" → 1 cycle
- **2-stage**: REG_INPUTA+B + REG_OUTPUT → 2 cycles
- **Full pipeline**: all 4 stages → 4 cycles (best Fmax)

---

## Full MULT18X18D Port Reference

### Parameters

| Parameter          | Values                          | Default      | Notes                                      |
|-------------------|--------------------------------|-------------|--------------------------------------------|
| REG_INPUTA_CLK    | "NONE","CLK0"–"CLK3"           | "NONE"      | Register stage for A input                 |
| REG_INPUTA_CE     | "CE0"–"CE3"                    | "CE0"       | Clock enable for A register                |
| REG_INPUTA_RST    | "RST0"–"RST3"                  | "RST0"      | Reset for A register                       |
| REG_INPUTB_CLK    | "NONE","CLK0"–"CLK3"           | "NONE"      |                                            |
| REG_INPUTB_CE     | "CE0"–"CE3"                    | "CE0"       |                                            |
| REG_INPUTB_RST    | "RST0"–"RST3"                  | "RST0"      |                                            |
| REG_INPUTC_CLK    | "NONE","CLK0"–"CLK3"           | "NONE"      | Register stage for C (ALU addend)          |
| REG_INPUTC_CE     | "CE0"–"CE3"                    | "CE0"       |                                            |
| REG_INPUTC_RST    | "RST0"–"RST3"                  | "RST0"      |                                            |
| REG_PIPELINE_CLK  | "NONE","CLK0"–"CLK3"           | "NONE"      | Internal pipeline register                 |
| REG_PIPELINE_CE   | "CE0"–"CE3"                    | "CE0"       |                                            |
| REG_PIPELINE_RST  | "RST0"–"RST3"                  | "RST0"      |                                            |
| REG_OUTPUT_CLK    | "NONE","CLK0"–"CLK3"           | "NONE"      | Output register for P                      |
| REG_OUTPUT_CE     | "CE0"–"CE3"                    | "CE0"       |                                            |
| REG_OUTPUT_RST    | "RST0"–"RST3"                  | "RST0"      |                                            |
| CLK0_DIV..CLK3_DIV| "ENABLED","DISABLED"           | "ENABLED"   | DSP column clock dividers                  |
| HIGHSPEED_CLK     | "NONE","CLK0"–"CLK3"           | "NONE"      | High-speed clock selection                 |
| GSR               | "ENABLED","DISABLED"           | "ENABLED"   | Global reset sensitivity                   |
| SOURCEB_MODE      | "B_SHIFT","ROUND"              | "B_SHIFT"   | "B_SHIFT"=normal multiply                  |
| MULT_BYPASS       | "DISABLED","ENABLED"           | "DISABLED"  | "ENABLED"=fully combinational              |
| RESETMODE         | "SYNC","ASYNC"                 | "SYNC"      |                                            |
| CAS_MATCH_REG     | "FALSE","TRUE"                 | "FALSE"     | For chained MAC accumulator matching       |

### Ports

| Port        | Direction | Width | Notes                                              |
|------------|-----------|-------|-----------------------------------------------------|
| CLK0..CLK3 | input     | 1     | Four DSP column clocks                              |
| CE0..CE3   | input     | 1     | Clock enables                                       |
| RST0..RST3 | input     | 1     | Resets                                              |
| A17..A0    | input     | 18    | Operand A (signed; A17=sign bit)                    |
| B17..B0    | input     | 18    | Operand B (signed; B17=sign bit)                    |
| C17..C0    | input     | 18    | Addend C forwarded to ALU54B; tie to 0 if unused    |
| P35..P0    | output    | 36    | Product A*B (signed)                                |
| SIGNEDA    | output    | 1     | Sign of A (cascade to ALU54B)                       |
| SIGNEDB    | output    | 1     | Sign of B (cascade to ALU54B)                       |
| SOUTSIGNED | output    | 1     | Sign of SOUT cascade bus                            |
| SOUT35..0  | output    | 36    | Cascade data bus to ALU54B SIN pins                 |

---

## ALU54B — 54-bit ALU/Accumulator

### Overview

The ALU54B takes the 36-bit product from the paired MULT18X18D (via SOUT/SIN cascade) and can:
- Accumulate (running sum): `ACCUM = ACCUM + PRODUCT`
- Add with a constant: `OUT = PRODUCT + C`
- Subtract: `OUT = C - PRODUCT`

**nextpnr limitation**: ALU54B requires placement in the same physical tile as its paired MULT18X18D. Use LPF placement if auto-P&R fails:
```
LOCATE COMP "mult_i" SITE "DSP0_0_0";
LOCATE COMP "alu_i"  SITE "DSP0_0_0";
```

### ALU54B Parameters

| Parameter      | Values                | Notes                                          |
|---------------|----------------------|------------------------------------------------|
| REG_INPUT*_CLK | "NONE","CLK0"–"CLK3" | Register stages for SRIN/SROUT cascade inputs  |
| OPCODEOP0_0    | 4-bit string         | ALU operation opcode — see below               |
| OPCODEOP1_0    | 4-bit string         | Secondary opcode                               |
| OPCODEOP0_1    | 4-bit string         |                                                |
| OPCODEOP1_1    | 4-bit string         |                                                |
| OPCODE_TYPE    | "STATIC","DYNAMIC"   | Static=from params; Dynamic=from port pins     |
| RESETMODE      | "SYNC","ASYNC"       |                                                |
| GSR            | "ENABLED","DISABLED" |                                                |

### Common Opcode Patterns

| Operation           | OPCODEOP0_0 | Notes                             |
|--------------------|------------|-----------------------------------|
| Accumulate (add)   | "0b0101"   | ACCUM = ACCUM + SIN               |
| Load (reset+add)   | "0b0110"   | ACCUM = SIN (load new value)      |
| Subtract           | "0b1001"   | ACCUM = ACCUM - SIN               |

---

## MAC Example: Dot Product using MULT18X18D + ALU54B

This shows a pipelined multiply-accumulate with 4-stage MULT and 2-stage ALU:

```systemverilog
module dot_product_mac (
  input  wire        clk,
  input  wire        rst,
  input  wire        load,    // load=1: reset accumulator; load=0: accumulate
  input  wire [17:0] a,       // signed 18-bit
  input  wire [17:0] b,       // signed 18-bit
  output wire [53:0] result
);

`ifdef SYNTHESIS
  // MULT: 2-stage pipeline (input + output)
  wire [35:0] sout;
  wire        soutsigned;

  MULT18X18D #(
    .REG_INPUTA_CLK("CLK0"), .REG_INPUTA_CE("CE0"), .REG_INPUTA_RST("RST0"),
    .REG_INPUTB_CLK("CLK0"), .REG_INPUTB_CE("CE0"), .REG_INPUTB_RST("RST0"),
    .REG_INPUTC_CLK("NONE"),
    .REG_PIPELINE_CLK("NONE"),
    .REG_OUTPUT_CLK("CLK0"),  .REG_OUTPUT_CE("CE0"), .REG_OUTPUT_RST("RST0"),
    .MULT_BYPASS("DISABLED"),
    .RESETMODE("SYNC"), .GSR("ENABLED"),
    .SOURCEB_MODE("B_SHIFT"), .CAS_MATCH_REG("FALSE")
  ) mult_i (
    .CLK0(clk),.CLK1(1'b0),.CLK2(1'b0),.CLK3(1'b0),
    .CE0(1'b1),.CE1(1'b0),.CE2(1'b0),.CE3(1'b0),
    .RST0(rst),.RST1(1'b0),.RST2(1'b0),.RST3(1'b0),
    .A17(a[17]),.A16(a[16]),.A15(a[15]),.A14(a[14]),
    .A13(a[13]),.A12(a[12]),.A11(a[11]),.A10(a[10]),
    .A9(a[9]),.A8(a[8]),.A7(a[7]),.A6(a[6]),
    .A5(a[5]),.A4(a[4]),.A3(a[3]),.A2(a[2]),.A1(a[1]),.A0(a[0]),
    .B17(b[17]),.B16(b[16]),.B15(b[15]),.B14(b[14]),
    .B13(b[13]),.B12(b[12]),.B11(b[11]),.B10(b[10]),
    .B9(b[9]),.B8(b[8]),.B7(b[7]),.B6(b[6]),
    .B5(b[5]),.B4(b[4]),.B3(b[3]),.B2(b[2]),.B1(b[1]),.B0(b[0]),
    .C17(1'b0),.C16(1'b0),.C15(1'b0),.C14(1'b0),
    .C13(1'b0),.C12(1'b0),.C11(1'b0),.C10(1'b0),
    .C9(1'b0),.C8(1'b0),.C7(1'b0),.C6(1'b0),
    .C5(1'b0),.C4(1'b0),.C3(1'b0),.C2(1'b0),.C1(1'b0),.C0(1'b0),
    .P35(),.P34(),.P33(),.P32(),.P31(),.P30(),.P29(),.P28(),
    .P27(),.P26(),.P25(),.P24(),.P23(),.P22(),.P21(),.P20(),
    .P19(),.P18(),.P17(),.P16(),.P15(),.P14(),.P13(),.P12(),
    .P11(),.P10(),.P9(),.P8(),.P7(),.P6(),.P5(),.P4(),
    .P3(),.P2(),.P1(),.P0(),
    .SIGNEDA(),.SIGNEDB(),.SOUTSIGNED(soutsigned),
    .SOUT35(sout[35]),.SOUT34(sout[34]),.SOUT33(sout[33]),.SOUT32(sout[32]),
    .SOUT31(sout[31]),.SOUT30(sout[30]),.SOUT29(sout[29]),.SOUT28(sout[28]),
    .SOUT27(sout[27]),.SOUT26(sout[26]),.SOUT25(sout[25]),.SOUT24(sout[24]),
    .SOUT23(sout[23]),.SOUT22(sout[22]),.SOUT21(sout[21]),.SOUT20(sout[20]),
    .SOUT19(sout[19]),.SOUT18(sout[18]),.SOUT17(sout[17]),.SOUT16(sout[16]),
    .SOUT15(sout[15]),.SOUT14(sout[14]),.SOUT13(sout[13]),.SOUT12(sout[12]),
    .SOUT11(sout[11]),.SOUT10(sout[10]),.SOUT9(sout[9]),.SOUT8(sout[8]),
    .SOUT7(sout[7]),.SOUT6(sout[6]),.SOUT5(sout[5]),.SOUT4(sout[4]),
    .SOUT3(sout[3]),.SOUT2(sout[2]),.SOUT1(sout[1]),.SOUT0(sout[0])
  );

  // ALU54B: accumulate or load
  wire [3:0] opcode = load ? 4'b0110 : 4'b0101; // LOAD or ACCUMULATE

  ALU54B #(
    .REG_INPUT0_CLK("CLK0"),  .REG_INPUT0_CE("CE0"),  .REG_INPUT0_RST("RST0"),
    .REG_OUTPUT_CLK("CLK0"),  .REG_OUTPUT_CE("CE0"),  .REG_OUTPUT_RST("RST0"),
    .OPCODE_TYPE("DYNAMIC"),
    .RESETMODE("SYNC"), .GSR("ENABLED")
  ) alu_i (
    .CLK0(clk),.CLK1(1'b0),.CLK2(1'b0),.CLK3(1'b0),
    .CE0(1'b1),.CE1(1'b0),.CE2(1'b0),.CE3(1'b0),
    .RST0(rst),.RST1(1'b0),.RST2(1'b0),.RST3(1'b0),
    .SINSIGNED(soutsigned),
    .SIN35(sout[35]),.SIN34(sout[34]),.SIN33(sout[33]),.SIN32(sout[32]),
    // ... connect all SIN bits from SOUT
    .OPCODEOP0_0(opcode[3]),.OPCODEOP1_0(opcode[2]),
    .OPCODEOP0_1(opcode[1]),.OPCODEOP1_1(opcode[0]),
    // ... R output is the 54-bit accumulator value
    .R53(result[53]),.R52(result[52]) // etc.
  );

`else
  // Behavioral MAC
  logic signed [17:0] a_r, b_r;
  logic signed [35:0] prod_r;
  logic signed [53:0] acc_r;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      a_r <= '0; b_r <= '0; prod_r <= '0; acc_r <= '0;
    end else begin
      a_r    <= $signed(a);
      b_r    <= $signed(b);
      prod_r <= a_r * b_r;
      acc_r  <= load ? $signed(prod_r) : (acc_r + $signed(prod_r));
    end
  end
  assign result = acc_r;
`endif

endmodule
```

---

## Unsigned Multiplication Patterns

```systemverilog
// Unsigned 16x16 -> 32-bit result
// Zero-extend to 18-bit with sign bit = 0
logic [17:0] a_ext = {2'b00, a_u16};
logic [17:0] b_ext = {2'b00, b_u16};
// P[31:0] is the 32-bit unsigned product; P[35:32] will be 0
// (since both sign bits are 0)

// Unsigned 9x9 -> 18-bit result using half of MULT18X18D
// (wastes the multiplier — use two for efficiency)
logic [17:0] a_9_ext = {9'b0, a_u9};
logic [17:0] b_9_ext = {9'b0, b_u9};
// P[17:0] is the 18-bit product
```
