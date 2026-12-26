# Programmable Protocol Emulator — reduced bring-up build

This is a temporary reduced configuration intended to isolate the physical-
design area/placement problem. It retains one programmable engine, host SPI
firmware loading, the IHP instruction SRAM, 12 GPIO channels, and shallow TX/RX
FIFOs. See [REDUCED_BUILD.md](REDUCED_BUILD.md) for the exact feature cuts and
host register map.

The full dual-engine, trace, interrupt, scratchpad, and 24-channel GPIO design
is not present in this build. Features are being removed temporarily for a
smaller baseline and can be reintroduced incrementally after the physical flow
is stable.

## Build notes

- `info.yaml` targets the Tiny Tapeout IHP 8x4 tile.
- The GDS workflow must run `bash scripts/fetch_sram_pdn_support.sh` before the
  Tiny Tapeout GDS action, as documented in `docs/sram-pdn-workflow-step.txt`.
- The simulation SRAM model is selected with `-DSIM`; physical builds use the
  foundry SRAM macro views.
- No GDS or timing signoff is claimed by this source bundle.
