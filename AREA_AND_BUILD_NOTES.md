# Area/build revision notes

This revision is a conservative RTL cleanup of `protocol-emulator-complete-rtl-fix1`.
It does not remove the two-engine architecture, instruction memory depth, FIFO depth,
trace depth, or host SPI programming interface.

## Changes made

- Removed reset writes to the two engine-local scratchpad arrays. Their contents are
  intentionally undefined after reset and firmware must initialize locations before
  reading them. This avoids putting the entire scratchpad behind the global reset tree
  and leaves the arrays eligible for memory inference in flows that support it.
- Made the signed 17-bit immediate extension explicit for branch-target arithmetic
  and DELAY register loading.
- Narrowed memory-mapped register-file array indices to the actual 5-bit index width.
- Renamed the top-level `register_file` instance to avoid hiding the internal `regs`
  array name in Verilator diagnostics.
- Reworked GPIO pin-map indexing to avoid the prior integer-width and sequential
  blocking-assignment warnings.
- Added `.gitignore` protection for Windows `*:Zone.Identifier` sidecar files and
  local build products. Added `scripts/cleanup_windows_metadata.sh` so the workflow can
  delete any sidecars before uploading artifacts.

## Important physical-design limitation

The supplied GDS log reports 16,053 sequential cells, 51,518 combinational cells,
58,183 buffers, and 1,954,983 um^2 total instance area against a 1,208,173 um^2
core. Global placement therefore fails at 165.899% utilization.

The same log reports `num_memory_bits: 0`: the current flow mapped the RTL arrays to
standard cells rather than hard SRAM macros. This cleanup is not sufficient to make
the design fit. Preserving all specified memory capacities in the allocated area
requires a supported SRAM-macro architecture and corresponding macro LEF/GDS/lib,
blackbox models, placement, and power-grid integration for the exact Tiny Tapeout
IHP process/shuttle. The existing source/config alone does not establish that those
views are available or that the macros can fit in this allocation, so no unverified
macro instances or guessed physical coordinates have been added.

## Verification status

- ZIP structure/integrity: checked when packaged.
- HDL compile, Verilator lint, simulation, synthesis, and placement: not run in this
  environment (the HDL tools are not installed here).
- Do not treat this revision as a placement-fit fix until the GitHub GDS workflow
  confirms successful global placement and the remaining physical checks.
