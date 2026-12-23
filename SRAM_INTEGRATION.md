# IHP SG13CMOS5L SRAM integration — first implementation stage

This bundle replaces the 256 x 32 instruction array with two physical
`RM_IHPSG13_1P_256x16_c2_bm_bist` macros. The two 16-bit macros form one
256 x 32 single-read-port instruction store. The two execution engines share
that port through round-robin fetch arbitration; a non-granted engine remains
in `S_FETCH`. Host firmware writes are broadcast to both halves. SRAM contents
are volatile and must be uploaded again after power-up/reset.

## Required GitHub Actions step

The IHP CMOS5L SRAM requires the upstream OpenDB stripe-extension helper. Add
this step **before** the Tiny Tapeout GDS action in the existing GDS workflow file (usually `.github/workflows/gds.yaml`):

```yaml
- name: Fetch IHP SRAM PDN helper
  run: bash scripts/fetch_sram_pdn_support.sh
```

The `librelane_plugin_sram_pdn.py` module in the repository root registers the
`Project.ExtendPowerStripes` step. `src/config.json` substitutes it immediately
after `OpenROAD.GeneratePDN`. The helper is fetched from TinyTapeout's official
`ttihp-cmos5l-sram-example` repository at build time because it tracks the
LibreLane/OpenROAD database API. The workflow runner therefore needs outbound
access to raw.githubusercontent.com.

## Physical assumptions to verify

- PDK: `ihp-sg13cmos5l`.
- Macro: `RM_IHPSG13_1P_256x16_c2_bm_bist`.
- Each macro uses the PDK GDS/LEF/lib views in `libs.ref/sg13cmos5l_sram`.
- SRAM power pins are `VDD!`, `VDDARRAY!`, `VSS!` and map to `VPWR`/`VGND`.
- Metal4 power-column geometry uses the official CMOS5L example's stripe
  parameters. SRAM PDN remains experimental and must be checked by LVS and
  IR-drop reports.
- Macro placement names in `MACROS` and `PDN_MACRO_CONNECTIONS` are the
  flattened hierarchy `core.imem.imem_lo` and `core.imem.imem_hi`.
  If the flow's flattened instance names differ, OpenROAD's macro instance
  check will report the actual names; update both config entries consistently.

## Important scope limitation

This stage migrates instruction memory only. The two scratchpads, four FIFOs,
and trace buffer are still RTL arrays and remain candidates for a subsequent
shared data-memory migration. Do not treat this stage as a completed area fix
or expect it alone to guarantee placement. The memory macro is single-port,
so instruction fetches now serialize when both engines request on the same
cycle. No ISA operation or engine has been removed.

## Simulation

`test/Makefile` defines `SIM` and includes `src/sram_model.v`, a simple
behavioral model for the macro. It is for RTL simulation only; silicon timing,
BIST, and foundry behavior are not modeled. The SRAM is intentionally not
cleared by reset, matching physical SRAM behavior.

## Verification required in CI

1. Lint/synthesis must show two instances of
   `RM_IHPSG13_1P_256x16_c2_bm_bist` and no inferred 8192-bit instruction RAM.
2. OpenROAD macro instance check must find both macros.
3. `Project.ExtendPowerStripes` must report stripes on both macros.
4. LVS must match and IR-drop must show VPWR/VGND connectivity.
5. Global placement must complete. Area fit is not claimed by this bundle.

Reference: https://github.com/TinyTapeout/ttihp-cmos5l-sram-example

## Placement tuning after the first SRAM-enabled GDS attempt

The next revision adjusts two LibreLane settings based on the post-CTS detailed-placement log:

- `PL_MAX_DISPLACEMENT_Y: 250` increases the detailed-placement vertical search limit from the 100 µm used in the failed run. The two remaining overlaps were between a tie cell/register and a clock buffer/register; allowing a larger legalizer search region gives the cells more legal rows to move into.
- `PL_RESIZER_HOLD_SLACK_MARGIN: 0.02` reduces the positive hold over-repair target from 0.10 ns. The failed run inserted 8,144 hold buffers before detailed placement. This still asks the resizer to repair negative hold slack; it reduces the extra positive margin, rather than disabling hold repair.

These are targeted placement/timing-repair changes, not a claim that placement or timing will pass. Recheck the post-CTS hold reports and detailed-placement checks in the next run. The PSM unconnected-shape warnings occur before/around the SRAM stripe extension and remain a separate signoff item; do not waive LVS or final power-connectivity checks based solely on this placement adjustment.

### Stage 3 placement follow-up

The latest run passed the earlier placement attempt further but stopped at
`DPL-0033`: one `sg13cmos5l_tiehi` instance overlapped a flip-flop after the
detailed-placement mirroring pass. The next configuration iteration:
- expands detailed-placement search to 1000 µm horizontally and 500 µm vertically;
- disables post-placement cell mirroring so it cannot reintroduce a local overlap;
- sets the hold-repair over-fix margin to 0 ns. Hold repair remains enabled; this
  removes only the extra positive-slack margin, not negative hold-slack repair.

These are placement/timing-closure experiments, not proof of legal placement or
timing closure. Re-run the full flow and inspect the new DPL and hold reports.
The earlier PSM-0069 power-connectivity warnings are independent and remain a
signoff item; do not waive final LVS/power-connectivity checks.
