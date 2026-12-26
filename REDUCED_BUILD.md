# Reduced bring-up build (temporary feature cut)

This version intentionally removes several subsystems to establish a smaller
physical-design baseline. It is a diagnostic milestone, not the final
competition architecture.

## Kept

- One programmable execution engine (engine 0).
- Host SPI mode-0 firmware upload and basic status/register access.
- 256 x 32-bit instruction storage using the two IHP 256 x 16 SRAM macros.
- Eight 32-bit general-purpose registers in the execution engine.
- Basic ALU, branch, GPIO read/write/enable, delay, wait, PUSH/PULL, IRQ opcode
  event output (not connected to an interrupt controller), and HALT.
- Twelve GPIO channels: eight input/output pairs through `ui_in`/`uo_out`,
  plus four bidirectional channels on `uio[7:4]`.
- One TX FIFO and one RX FIFO, each reduced from 16 entries to 4 entries.

## Temporarily removed or disabled

- Engine 1 and all dual-engine arbitration/ownership logic.
- Per-engine 32-word scratchpad. `LOAD` (0x17) and `STORE` (0x18) now fault
  and halt execution; programs using these opcodes must be rewritten.
- Trace capture buffer and trace read command (0x09).
- Event aggregation and interrupt controller. The `IRQ` instruction remains
  decodable but its event output is not connected to a system interrupt.
- 24-channel logical GPIO mapping, remapping, ownership, edge detection and
  input/output inversion. Only 12 direct channels remain.
- System register file and its advanced configuration/status registers.
- FIFO depth reduced from 16 to 4 words per direction.

## Reduced host interface

The SPI packet format remains: command, address, word count, then little-endian
32-bit words for writes. Supported commands in this build:

| Command | Meaning |
|---|---|
| `0x01` | Write register: `0x12` sets start PC |
| `0x02` | Read reduced register map: `0x00` ID, `0x10` engine status, `0x12` PC, `0x13` cycle count, `0x14` TX FIFO status, `0x15` RX FIFO status |
| `0x03` | Write instruction SRAM; only while engine is stopped |
| `0x04` | Read instruction SRAM; only while engine is stopped |
| `0x05` | Write engine TX FIFO |
| `0x06` | Read engine RX FIFO |
| `0x07` | Engine control payload: bit 0 start, bit 1 stop, bit 2 reset |
| `0x08` | Read compact engine status |

The engine's GPIO width is 12 in this build. GPIO instruction operands outside
0..11 fault. The instruction memory remains volatile; upload firmware after
power-up/reset.

## Physical-design experiment

The IHP SRAM macro placement, PDN configuration, and timing-flow settings are
carried forward unchanged from the stage-6 bundle. The intended experiment is
to determine whether removing the second engine, scratchpad, trace/register
arrays, and reducing FIFO storage lowers placement utilization and hold-repair
cell pressure enough for detailed placement to complete.

Do not interpret a successful placement as signoff. Check final timing, SRAM
power connectivity, LVS, DRC, and the competition's required checks separately.
