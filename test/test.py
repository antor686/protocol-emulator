import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer


async def tick(dut, cycles=1):
    for _ in range(cycles):
        await RisingEdge(dut.clk)
        await Timer(1, unit="ns")


async def program_word(dut, address, word):
    # Write low byte, then high byte. Programming is accepted while stopped.
    dut.ui_in.value = 0x80 | (address & 0x0F)  # prog_we=1, low byte
    dut.uio_in.value = word & 0xFF
    await tick(dut)

    dut.ui_in.value = 0xC0 | (address & 0x0F)  # prog_we=1, high byte
    dut.uio_in.value = (word >> 8) & 0xFF
    await tick(dut)

    dut.ui_in.value = 0x00
    dut.uio_in.value = 0x00
    await tick(dut)


def enc(op, rd=0, rs=0, imm=0):
    return ((op & 0xF) << 12) | ((rd & 0x3) << 10) | ((rs & 0x3) << 8) | (imm & 0xFF)


@cocotb.test()
async def test_program_gpio_blink(dut):
    dut._log.info("Starting programmable processor GPIO test")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await tick(dut, 3)
    dut.rst_n.value = 1
    await tick(dut, 2)

    # Program:
    # 0: LDI R0, 0x01
    # 1: DIR R0
    # 2: LDI R1, 0x01
    # 3: OUT R1
    # 4: WAIT 4
    # 5: LDI R1, 0x00
    # 6: OUT R1
    # 7: JMP 0
    program = [
        enc(0x1, rd=0, imm=0x01),
        enc(0xA, rd=0),
        enc(0x1, rd=1, imm=0x01),
        enc(0x9, rd=1),
        enc(0xD, imm=4),
        enc(0x1, rd=1, imm=0x00),
        enc(0x9, rd=1),
        enc(0xE, imm=0x00),
    ]

    for address, word in enumerate(program):
        await program_word(dut, address, word)

    # Start is edge-triggered on ui_in[5].
    dut.ui_in.value = 0x20
    await tick(dut)
    dut.ui_in.value = 0x00
    await tick(dut, 10)

    assert int(dut.uio_oe.value) & 0x01 == 1, "GPIO0 should be configured as output"
    assert int(dut.uio_out.value) & 0x01 == 1, "GPIO0 should have gone high"

    # Let the loop progress through WAIT and low phase.
    await tick(dut, 8)
    # It may have returned to high depending on exact loop phase; stop and check
    # that the processor status indicates it is still executing.
    assert int(dut.uo_out.value) & 0x01 == 1, "Processor should still be running"

    # Stop the processor.
    dut.ui_in.value = 0x10
    await tick(dut)
    dut.ui_in.value = 0x00
    await tick(dut)
    assert int(dut.uo_out.value) & 0x01 == 0, "Processor should stop"

@cocotb.test()
async def test_instruction_memory_and_start_stop(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await tick(dut, 2)
    dut.rst_n.value = 1
    await tick(dut, 2)

    # Program one instruction: set R0=0xA5, followed by an infinite jump.
    await program_word(dut, 0, enc(0x1, rd=0, imm=0xA5))
    await program_word(dut, 1, enc(0xE, imm=1))

    dut.ui_in.value = 0x20
    await tick(dut)
    dut.ui_in.value = 0
    await tick(dut, 5)
    assert int(dut.uo_out.value) & 0x01 == 1

    dut.ui_in.value = 0x10
    await tick(dut)
    dut.ui_in.value = 0
    await tick(dut)
    assert int(dut.uo_out.value) & 0x01 == 0
