# Programmable Protocol Emulator RTL bundle

This bundle implements the Revision 1.0 architecture as synthesizable SystemVerilog source.

## RTL files

- `protocol_emulator_top.sv`: Tiny Tapeout wrapper and subsystem integration.
- `execution_engine.sv`: two independent instruction engines, instantiated twice.
- `instruction_memory.sv`: 256 x 32-bit shared single-port instruction memory. The two engines share its read port through round-robin arbitration; host writes are accepted only while both engines are halted.
- `instruction_decoder.sv`, `execution_alu.sv`, `register_bank.sv`: ISA decode, ALU and per-engine register bank.
- `fifo_sync.sv`: 16 x 32-bit FIFO used for each engine TX/RX path.
- `gpio_controller.sv`: 24 logical GPIO channels, synchronized inputs, ownership checks and logical-to-physical mapping.
- `host_spi_interface.sv`: mode-0, MSB-first SPI slave sampling at the main-clock rate.
- `register_file.sv`: system register map.
- `timing_unit.sv`: reusable cycle/delay counter block; execution timing is currently implemented in the engine FSM.
- `event_controller.sv`, `interrupt_controller.sv`, `trace_controller.sv`, `reset_controller.sv`: event, interrupt, capture and reset infrastructure.

## Instruction encoding

`[31:26] opcode`, `[25:23] A`, `[22:20] B`, `[19:17] C`, `[16:0] signed immediate`.
The opcode table is the table in the supplied Revision 1.0 specification. `LOAD` and `STORE` use a 32-word engine-local scratchpad addressed by the nonnegative immediate. This is the selected interpretation of the specification's otherwise undefined “internal register interface”.

## Host SPI packet format

A transaction starts with three bytes: command, address, word count. Write payload words follow in little-endian byte order. The host SPI interface is mode 0, MSB-first. Invalid command IDs shift the defined `0xBAD00003` error word; invalid register reads return `0xBAD00001`; an instruction-memory read attempted while engine 0 is running returns `0xBAD00002`. Rejected host register or instruction-memory writes set `GLOBAL_STATUS[6]`. Supported command values are:

| Value | Command | Address interpretation |
|---:|---|---|
| 0x01 | WRITE_REG | system register word address |
| 0x02 | READ_REG | system register word address |
| 0x03 | WRITE_IMEM | instruction word address; accepted only while both engines are halted |
| 0x04 | READ_IMEM | instruction word address |
| 0x05 | WRITE_FIFO | address bit 0 selects engine TX FIFO |
| 0x06 | READ_FIFO | address bit 0 selects engine RX FIFO |
| 0x07 | CONTROL | address bit 0 selects engine; payload bit 0=start, bit 1=stop, bit 2=reset |
| 0x08 | STATUS | system status read |
| 0x09 | READ_TRACE | capture entry index in address[5:0] (RTL extension) |

For write commands, length is the number of 32-bit words. Read responses are one 32-bit word, shifted MSB-first after the header. Payload bytes are little-endian. The current RTL host response path returns one word per read transaction; use a separate transaction for each subsequent word.

## System register field decisions

- `GLOBAL_CONTROL` (0x02): bit 31 clears FIFO sticky overflow/underflow flags; bit 30 clears the sticky host-command error flag.
- `GLOBAL_STATUS` (0x03): bits 0-5 are engine halt/run/fault status; bit 6 is the sticky host-command error flag.
- `INTERRUPT_ENABLE` (0x04) and `INTERRUPT_PENDING` (0x05): bits 0-9 correspond to engine-0 halt, engine-1 halt, engine-0 FIFO threshold, engine-1 FIFO threshold, GPIO rising edge, GPIO falling edge, execution fault/explicit IRQ, GPIO ownership fault, timing timeout, trace full. Pending is write-one-to-clear.
- `GPIO_OWNERSHIP` (0x06): bits 0-23; 0 assigns engine 0, 1 assigns engine 1.
- `GPIO_MAP_CONFIG` (0x07): bits 1:0 rotate the four physical protocol bidirectional pins across logical GPIO channels 8-23. Logical channels 0-7 map to the eight input-only `ui_in` pins.
- `GPIO_INPUT_INVERT` (0x0D) and `GPIO_OUTPUT_INVERT` (0x0E) are implementation-defined extension registers; bits 0-23 select inversion for the corresponding logical GPIO channel.
- `GPIO_OUTPUT` (0x09) and `GPIO_OUTPUT_ENABLE` (0x0A): bits 0-23 are logical output and output-enable values.
- `TRACE_CONTROL` (0x0B): bit 0 enable, bit 1 arm/rearm, bit 2 software trigger, bits 31:8 logical GPIO trigger mask.
- Engine control registers (0x10/0x18): bit 0 start, bit 1 stop, bit 2 reset. PC registers (0x12/0x1A) set start PC.

Trace entries are 32 bits: `[31:24]` low eight timestamp bits, `[23:1]` logical GPIO snapshot bits 22:0, `[0]` falling-edge indicator. The trigger mask covers 24 logical GPIOs. The 32-bit entry width in the supplied specification cannot preserve a full 32-bit timestamp plus all 24 GPIO bits plus event type, so this compact allocation is used.

## Physical GPIO allocation

The four host SPI pins occupy `uio[3:0]`. The remaining `uio[7:4]` are the four bidirectional protocol pins. `ui_in[7:0]` provide eight additional input-only physical channels. Thus 24 logical GPIOs are multiplexed onto 12 physical channels; logical channels 8-23 share the four bidirectional pins and cannot all be driven independently at once. This is a physical pin-count limitation, not a protocol-specific peripheral restriction.

## Verification

Run the Cocotb suite from `test/` using the repository's normal Icarus/Cocotb environment:

```sh
make
```

The supplied `test_system.py` includes reset/idle, decoder field, dual-read register-bank, FIFO full/empty/order/simultaneous-operation, and GPIO mapping/ownership tests. The integrated host-SPI and two-engine protocol tests remain to be expanded as the host transaction behavior is exercised. The UART/SPI/I2C files under `firmware/` are program sketches, not yet verified end-to-end protocol demonstrations.

## IHP SRAM instruction memory

The 256x32 instruction memory is implemented using two 256x16 IHP
SG13CMOS5L SRAM macros. Host write data is staged on the falling clock edge
to satisfy the macro input hold requirement and avoid excessive post-CTS hold
buffer insertion. Both engines share the single physical read port;
round-robin arbitration grants one fetch per cycle when both engines request.
The non-granted engine remains in the fetch state. Host program writes are
broadcast to both 16-bit halves. Firmware must be uploaded after reset/power-up
because SRAM is volatile and is not cleared by reset.

For simulation, `-DSIM` selects `src/sram_model.v`. The physical build uses the
black-box declaration in `src/sram_bb.v` and macro views from the PDK.


Stage 5 note: the instruction SRAM command, address, and data are captured on the falling edge and consumed by the macro on the following rising edge. The post-CTS hold-repair step is deferred to post-global-route timing repair; verify the final timing reports in the pinned LibreLane flow.
