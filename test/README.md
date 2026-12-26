# Reduced-build test notes

The Cocotb testbench retains standalone tests for the instruction decoder,
register bank, FIFO, and GPIO controller. The integrated top now has one engine
and a reduced host register map; the previous dual-engine/trace/system-register
expectations do not apply.

Run from this directory in the configured Icarus/Cocotb environment:

```sh
make
```

The behavioral SRAM model is selected by `-DSIM`. This is not a foundry SRAM
model and does not validate macro timing, PDN, LVS, or physical signoff.
