<!---
This file is used to generate your project datasheet. Please fill in the information below and delete any unused sections.
-->

## How it works

A small reprogrammable 8-bit CPU whose instructions read and write the chip's pins with cycle-exact timing, so a program can emulate serial protocols (UART, SPI, I2C included as examples).

* 8 registers (`r0`-`r7`), Z and C flags, 16-bit instructions, 128-word program memory (flip-flops).
* Every instruction takes 1 cycle; a taken branch takes 2.
* A free-running 16-bit **period timer** gives drift-free timing: `SETP n` sets the period, `SYNC`/`SYNCH` restart it (`SYNCH` makes the first tick land half a period later, for mid-bit sampling), and `TICK` stalls until the next tick.
* All inputs pass through 2-flop synchronisers (2 cycles of latency).

### Instruction set

Word layout: `[15:11]` opcode, `[10:8]` register / pin index / sub-op, `[7:0]` imm8 (or `[2:0]` = rs, or `[6:0]` = branch target).

| Opcode | Mnemonic | Effect |
|---|---|---|
| 00 | NOP / TICK / SYNC / SYNCH / HALT | sub-op in `[10:8]` = 0..4 |
| 01 | LDI rd, imm | rd = imm |
| 02 | MOV rd, rs | rd = rs |
| 03-04 | ADD / SUB rd, rs | rd = rd op rs (Z, C=carry/borrow) |
| 05-07 | AND / OR / XOR rd, rs | Z |
| 08 | ADDI rd, imm | Z, C |
| 09 | CMPI rd, imm | flags only |
| 0A | ANDI rd, imm | Z |
| 0B-0C | SHL / SHR rd | shift by 1, C = bit shifted out |
| 0D-11 | JMP / JZ / JNZ / JC / JNC addr | |
| 12-13 | JIH / JIL pin, addr | jump if `ui_in[pin]` is 1 / 0 |
| 14-15 | JBH / JBL pin, addr | jump if `uio_in[pin]` is 1 / 0 |
| 16 | WRO rd | `uo_out` = rd |
| 17-18 | SETO / CLRO mask | set / clear bits of `uo_out` |
| 19-1A | SETB / CLRB mask | set / clear bits of `uio_out` |
| 1B-1C | OEON / OEOFF mask | enable / disable `uio` output drivers (open-drain: keep `uio_out`=0 and toggle OE) |
| 1D-1E | RDI / RDB rd | rd = `ui_in` / `uio_in` |
| 1F | SETPL / SETPH imm | timer period low / high byte |

Assembler: `python3 toolchain/pasm.py toolchain/programs/uart_echo.asm -D BIT=521 -o uart.hex`

### Loading a program

Pull `LD_EN` (ui[7]) high; the CPU is held in reset. For each 16-bit word, MSB first, put each bit on `LD_DATA` (ui[5]) and pulse `LD_CLK` (ui[6]) (keep `LD_CLK` slower than clk/4). Hold `LD_EN` high for 4+ clock cycles after the last bit, then drop it: the CPU starts at address 0. The program must be reloaded after every power-up.

## How to test

`cd test && make` runs the cocotb tests (loader, timer, UART echo, SPI master, I2C write). Without a Verilog simulator, `python3 toolchain/test_model.py` runs the same programs and benches on a Python model of the CPU.

## External hardware

Example pin use: UART RX ui[0] / TX uo[0]; SPI SCLK uo[1], MOSI uo[2], CS_N uo[3], MISO ui[1]; I2C SCL uio[0], SDA uio[1] (needs external pull-ups).
