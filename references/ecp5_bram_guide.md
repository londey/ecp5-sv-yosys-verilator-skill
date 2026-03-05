# ECP5 DP16KD BRAM Guide

## Overview
ECP5 block RAMs are true dual-port 16Kbit cells. Each port independently configures width, so they can be asymmetric.

## Width Modes

| DATA_WIDTH | Address Bits | Data Bits | Parity Bits | Total |
|-----------|--------------|-----------|-------------|-------|
| 1         | 14           | 1         | 0           | 1     |
| 2         | 13           | 2         | 0           | 2     |
| 4         | 12           | 4         | 0           | 4     |
| 9         | 11           | 8         | 1           | 9     |
| 18        | 10           | 16        | 2           | 18    |
| 36        | 9            | 32        | 4           | 36    |

## Port Naming Convention

Each port (A/B) has:
- `ADA13:ADA0` / `ADB13:ADB0` — address (14 bits, upper bits tied for narrower widths)
- `DIA17:DIA0` / `DIB17:DIB0` — data input (tie unused high bits to 0)
- `DOA17:DOA0` / `DOB17:DOB0` — data output
- `WEA/WEB` — write enable
- `CEA/CEB` — clock enable
- `OCEA/OCEB` — output register clock enable
- `CLKA/CLKB` — clocks
- `RSTA/RSTB` — synchronous reset
- `CSA0-2/CSB0-2` — chip select decode (tie to 0b000 for always-selected)

## SDP (Simple Dual-Port) Mode

For write-only port A, read-only port B: set `WRITEMODE_A("WRITETHROUGH")` and `WRITEMODE_B("NORMAL")`.

```systemverilog
// Example: 1K × 16-bit true SDP
// Port A = write, Port B = read
DP16KD #(
  .DATA_WIDTH_A(18),  // 16-bit data + 2 parity
  .DATA_WIDTH_B(18),
  .REGMODE_A("NOREG"),
  .REGMODE_B("NOREG"),
  .RESETMODE("SYNC"),
  .ASYNC_RESET_RELEASE("SYNC"),
  .WRITEMODE_A("NORMAL"),
  .WRITEMODE_B("NORMAL"),
  .GSR("ENABLED"),
  .INIT_DATA("STATIC"),
  .CSDECODE_A("0b000"),
  .CSDECODE_B("0b000")
) bram (
  // Port A — Write
  .CLKA(clk_w), .CEA(1'b1), .OCEA(1'b0), .RSTA(1'b0),
  .WEA(we),
  .CSA0(1'b0), .CSA1(1'b0), .CSA2(1'b0),
  .ADA13(1'b0), .ADA12(1'b0), .ADA11(1'b0), .ADA10(1'b0),
  .ADA9(waddr[9]), .ADA8(waddr[8]), .ADA7(waddr[7]), .ADA6(waddr[6]),
  .ADA5(waddr[5]), .ADA4(waddr[4]), .ADA3(waddr[3]), .ADA2(waddr[2]),
  .ADA1(waddr[1]), .ADA0(waddr[0]),
  .DIA17(1'b0), .DIA16(1'b0),
  .DIA15(din[15]), .DIA14(din[14]), .DIA13(din[13]), .DIA12(din[12]),
  .DIA11(din[11]), .DIA10(din[10]), .DIA9(din[9]),   .DIA8(din[8]),
  .DIA7(din[7]),   .DIA6(din[6]),   .DIA5(din[5]),   .DIA4(din[4]),
  .DIA3(din[3]),   .DIA2(din[2]),   .DIA1(din[1]),   .DIA0(din[0]),
  .DOA17(), .DOA16(), .DOA15(), .DOA14(), .DOA13(), .DOA12(),
  .DOA11(), .DOA10(), .DOA9(),  .DOA8(),  .DOA7(),  .DOA6(),
  .DOA5(),  .DOA4(),  .DOA3(),  .DOA2(),  .DOA1(),  .DOA0(),

  // Port B — Read
  .CLKB(clk_r), .CEB(1'b1), .OCEB(1'b1), .RSTB(1'b0),
  .WEB(1'b0),
  .CSB0(1'b0), .CSB1(1'b0), .CSB2(1'b0),
  .ADB13(1'b0), .ADB12(1'b0), .ADB11(1'b0), .ADB10(1'b0),
  .ADB9(raddr[9]), .ADB8(raddr[8]), .ADB7(raddr[7]), .ADB6(raddr[6]),
  .ADB5(raddr[5]), .ADB4(raddr[4]), .ADB3(raddr[3]), .ADB2(raddr[2]),
  .ADB1(raddr[1]), .ADB0(raddr[0]),
  .DIB17(1'b0), .DIB16(1'b0), .DIB15(1'b0), .DIB14(1'b0),
  .DIB13(1'b0), .DIB12(1'b0), .DIB11(1'b0), .DIB10(1'b0),
  .DIB9(1'b0),  .DIB8(1'b0),  .DIB7(1'b0),  .DIB6(1'b0),
  .DIB5(1'b0),  .DIB4(1'b0),  .DIB3(1'b0),  .DIB2(1'b0),
  .DIB1(1'b0),  .DIB0(1'b0),
  .DOB17(), .DOB16(),
  .DOB15(dout[15]), .DOB14(dout[14]), .DOB13(dout[13]), .DOB12(dout[12]),
  .DOB11(dout[11]), .DOB10(dout[10]), .DOB9(dout[9]),   .DOB8(dout[8]),
  .DOB7(dout[7]),   .DOB6(dout[6]),   .DOB5(dout[5]),   .DOB4(dout[4]),
  .DOB3(dout[3]),   .DOB2(dout[2]),   .DOB1(dout[1]),   .DOB0(dout[0])
);
```

## Address Mapping for Different Widths

For `DATA_WIDTH=18` (10-bit effective address for 1K entries):
- Connect `ADA9:ADA0` to your address
- Tie `ADA13:ADA10` to `1'b0`

For `DATA_WIDTH=9` (11-bit effective address for 2K entries):
- Connect `ADA10:ADA0` to your address
- Tie `ADA13:ADA11` to `1'b0`

## REGMODE

- `"NOREG"` — combinational read (output changes next cycle after address changes)
- `"OUTREG"` — registered output (one extra cycle of latency, but better timing)

## Verilator Behavioral Equivalent

```systemverilog
// For simulation: infer as behavioral RAM
// (much simpler than DP16KD port mapping)
`ifndef SYNTHESIS
module dp_bram_1k16 (
  input  wire        clk_w,
  input  wire        we,
  input  wire [9:0]  waddr,
  input  wire [15:0] din,
  input  wire        clk_r,
  input  wire [9:0]  raddr,
  output logic [15:0] dout
);
  (* ram_style = "block" *)
  logic [15:0] mem [0:1023];
  always_ff @(posedge clk_w) if (we) mem[waddr] <= din;
  always_ff @(posedge clk_r) dout <= mem[raddr];
endmodule
`endif
```

## INIT_DATA

To pre-initialize BRAM at bitstream load:
```systemverilog
DP16KD #(
  .INIT_DATA("STATIC"),
  .INITVAL_00("0x..."), // 40 hex digits = 160 bits = 10 × 16-bit words
  // INITVAL_00 through INITVAL_3F (64 segments)
  ...
)
```
Each `INITVAL_xx` is a 40-character hex string. Use `ecpbram` tool or write a script to generate from a binary file.
