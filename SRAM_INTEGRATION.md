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


## Stage 4: SRAM write-data hold-timing correction

The latest detailed-routing timeout was traced to a timing-repair problem, not
only to router settings. After CTS, OpenROAD found **7,509 hold-violating
endpoints**, and inserted **7,594 hold buffers**. The worst repeated endpoints
were the two SRAM macros' `A_DIN[*]` pins. Those buffers increased movable
instance area by approximately 14% and contributed substantially to routing
congestion. Global placement also reported weighted congestion above 1.0, and
global routing finished with congestion. Detailed routing then spent hours
reducing tens of thousands of violations before the workflow timeout.

The RTL now captures the 32-bit instruction write-data bus on the falling
edge of `clk` before it reaches the SRAM macros. The host SPI interface updates
`word_data` on the rising edge and holds it until the next rising edge, so the
falling-edge stage provides a half-cycle of stable data before the SRAM's
rising-edge write. The host write-enable/address protocol is unchanged; the
SRAM write still occurs on the next rising edge at which the registered
`write_enable` is active. This is intended to remove the extreme hold repair
requirement on the macro data pins without disabling hold repair.

`GRT_RESIZER_HOLD_SLACK_MARGIN` is also set to 0 ns, matching the existing
`PL_RESIZER_HOLD_SLACK_MARGIN` setting. Negative hold slack remains subject to
repair; the change removes only extra positive margin.

### What to check in the next run

1. In the post-CTS timing-repair log, check whether the 7,509 SRAM `A_DIN[*]`
   endpoints disappear or fall sharply.
2. Check that the inserted hold-buffer count is no longer in the thousands.
3. Check global-placement congestion and the global-routing congestion report.
4. Confirm host firmware writes still pass simulation, since the write-data
   bus now crosses a falling-edge staging register.
5. Recheck SRAM PDN connectivity/LVS independently; the earlier `PSM-0069`
   warnings are not fixed by this RTL timing change.

This is a targeted timing/physical-design correction. It is not a claim that
detailed routing, LVS, DRC, or tapeout signoff now passes.


## Stage 5: SRAM input timing and deferred hold repair

The latest CI log failed in `OpenROAD.ResizerTimingPostCTS`, not in detailed
routing. The log reported 7,441 hold-violating endpoints before repair and
inserted 7,480 hold buffers. The worst endpoints included
`core.imem.imem_hi/A_ADDR[7]` and `core.imem.imem_lo/A_ADDR[6]`
(WNS approximately -0.390 ns). The post-repair placement still had 36
overlaps / padding violations and 73 unresolved legalizer violations.

The previous falling-edge register only captured SRAM write data. Stage 5
captures the complete SRAM command bundle on the falling edge: address,
enable, write/read controls, and write data. This directly targets the
observed macro address hold paths while retaining the same synchronous
macro access edge (the SRAM consumes the registered request on the next
rising edge).

The flow configuration also defers timing repair from immediately after CTS
to after global routing:

- `RUN_POST_CTS_RESIZER_TIMING: false`
- `RUN_POST_GRT_RESIZER_TIMING: true`
- `GRT_RESIZER_HOLD_SLACK_MARGIN: 0.0`

The post-CTS log reported no setup violations, so the failing post-CTS step
was dominated by hold repair and its resulting placement congestion. Deferring
hold repair allows the placer to legalize the design before hold buffers are
inserted, and gives the later repair step routed/global-route parasitics.
LibreLane documents post-GRT timing repair as experimental; this setting must
be validated in the user's pinned flow version.

This change is not a waiver of hold timing. Final setup/hold reports must
show clean timing after post-GRT repair, and final SRAM power connectivity /
LVS checks remain required. No placement checks, hold checks, or LVS checks
are disabled.
