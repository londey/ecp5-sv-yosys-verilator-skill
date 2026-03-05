# ECP5 PLL Parameter Reference

## Frequency Formula
```
f_VCO = f_in * CLKFB_DIV
f_out = f_VCO / CLKOP_DIV
```
VCO must be in range **400 MHz – 800 MHz**.

## Common Configurations (25 MHz input)

| f_out | CLKFB_DIV | CLKOP_DIV | f_VCO  | Notes                    |
|-------|-----------|-----------|--------|--------------------------|
| 25    | 1         | 1         | 25     | ⚠ VCO below range       |
| 50    | 4         | 2         | 100    | ⚠ VCO below range       |
| 100   | 16        | 4         | 400    | ✅ VCO at minimum       |
| 133   | 16        | 3         | 400    | ✅                      |
| 150   | 24        | 4         | 600    | ✅ Common CPU clock     |
| 200   | 16        | 2         | 400    | ✅                      |
| 250   | 20        | 2         | 500    | ✅                      |
| 300   | 24        | 2         | 600    | ✅                      |
| 400   | 16        | 1         | 400    | ✅                      |

## Common Configurations (12 MHz input — e.g. RP2040 USB PLL bypass)

| f_out | CLKFB_DIV | CLKOP_DIV | f_VCO  |
|-------|-----------|-----------|--------|
| 48    | 40        | 10        | 480    |
| 120   | 40        | 4         | 480    |
| 200   | 50        | 3         | 600    |

## Generating Parameters with ecppll

```bash
# Install: comes with prjtrellis / nextpnr ECP5 tools
ecppll -i 25 --clkout0 100 -f pll_25_to_100.sv
ecppll -i 25 --clkout0 150 --clkout1 75 -f pll_multiout.sv  # multiple outputs
```

The generated file is a synthesizable Verilog wrapper around `EHXPLLL`. Wrap it with `ifdef SYNTHESIS` as described in SKILL.md.

## Phase Parameters
- `CLKOP_CPHASE`: coarse phase (0–6, each step = 45°/CLKOP_DIV)
- `CLKOP_FPHASE`: fine phase (0–7, each step = coarse_step/8)
- Most designs: leave both at 0

## Lock Timing
- PLL typically locks within ~100 µs after CLKI is stable
- Always register `LOCK` once before releasing downstream reset:
```systemverilog
always_ff @(posedge clk or negedge pll_lock) begin
  if (!pll_lock) rst_r <= 2'b11;
  else           rst_r <= {rst_r[0], 1'b0};
end
assign sys_rst = rst_r[1];
```
