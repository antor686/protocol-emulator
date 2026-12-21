import cocotb
from cocotb.triggers import Timer, RisingEdge


async def settle():
    await Timer(1, unit="ns")


@cocotb.test()
async def reset_and_idle(dut):
    await Timer(40, unit="ns")
    assert int(dut.uio_oe.value) == 0
    assert (int(dut.uo_out.value) & 0x18) == 0


@cocotb.test()
async def instruction_decoder_fields(dut):
    # ADD R3, R4, R5, immediate=0x123
    instruction = (0x03 << 26) | (3 << 23) | (4 << 20) | (5 << 17) | 0x123
    dut.dec_instruction.value = instruction
    await settle()
    assert int(dut.dec_opcode.value) == 0x03
    assert int(dut.dec_a.value) == 3
    assert int(dut.dec_b.value) == 4
    assert int(dut.dec_c.value) == 5
    assert int(dut.dec_immediate.value) == 0x123
    assert int(dut.dec_illegal.value) == 0


@cocotb.test()
async def register_bank_dual_read(dut):
    dut.rb_we.value = 0
    dut.rb_ra.value = 0
    dut.rb_rb.value = 0
    await Timer(30, unit="ns")
    for addr in range(8):
        dut.rb_wa.value = addr
        dut.rb_wdata.value = 0xA5000000 | addr
        dut.rb_we.value = 1
        await RisingEdge(dut.clk)
    dut.rb_we.value = 0
    dut.rb_ra.value = 2
    dut.rb_rb.value = 7
    await settle()
    assert int(dut.rb_rdata_a.value) == 0xA5000002
    assert int(dut.rb_rdata_b.value) == 0xA5000007


@cocotb.test()
async def fifo_full_empty_and_order(dut):
    dut.fifo_wr_en.value = 0
    dut.fifo_rd_en.value = 0
    dut.fifo_clear.value = 1
    await RisingEdge(dut.clk)
    dut.fifo_clear.value = 0
    assert int(dut.fifo_empty.value) == 1
    for value in range(16):
        dut.fifo_wr_data.value = value + 100
        dut.fifo_wr_en.value = 1
        await RisingEdge(dut.clk)
    dut.fifo_wr_en.value = 0
    await settle()
    assert int(dut.fifo_full.value) == 1
    assert int(dut.fifo_occupancy.value) == 16

    # A write while full is rejected and sets the sticky overflow flag.
    dut.fifo_wr_data.value = 999
    dut.fifo_wr_en.value = 1
    await RisingEdge(dut.clk)
    dut.fifo_wr_en.value = 0
    await settle()
    assert int(dut.fifo_overflow.value) == 1
    assert int(dut.fifo_occupancy.value) == 16

    # Simultaneous read/write at full preserves occupancy and order.
    dut.fifo_clear.value = 1
    dut.fifo_wr_en.value = 1
    dut.fifo_rd_en.value = 1
    await RisingEdge(dut.clk)
    dut.fifo_clear.value = 0
    dut.fifo_wr_en.value = 0
    dut.fifo_rd_en.value = 0
    await settle()
    assert int(dut.fifo_occupancy.value) == 16
    for value in range(1, 16):
        await settle()
        assert int(dut.fifo_rd_data.value) == value + 100
        dut.fifo_rd_en.value = 1
        await RisingEdge(dut.clk)
    dut.fifo_rd_en.value = 1
    await settle()
    assert int(dut.fifo_rd_data.value) == 999
    await RisingEdge(dut.clk)
    dut.fifo_rd_en.value = 0
    await settle()
    assert int(dut.fifo_empty.value) == 1
    assert int(dut.fifo_occupancy.value) == 0

    # Reading empty sets underflow without changing occupancy.
    dut.fifo_rd_en.value = 1
    await RisingEdge(dut.clk)
    dut.fifo_rd_en.value = 0
    await settle()
    assert int(dut.fifo_underflow.value) == 1


@cocotb.test()
async def gpio_mapping_and_ownership(dut):
    # Logical pin 0 maps to physical input 0; logical pin 8 maps to UIO physical 8.
    pin_map = 0
    for pin in range(24):
        physical = 0 if pin == 0 else (8 if pin == 8 else 0)
        pin_map |= physical << (4 * pin)
    dut.gpio_pin_map.value = pin_map
    dut.gpio_physical_in.value = 1
    for _ in range(4):
        await RisingEdge(dut.clk)
    await settle()
    assert int(dut.gpio_logical_in.value) & 1

    dut.gpio_e0_out.value = 1 << 8
    dut.gpio_e0_oe.value = 1 << 8
    await settle()
    assert (int(dut.gpio_physical_out.value) >> 8) & 1
    assert (int(dut.gpio_physical_oe.value) >> 8) & 1

    # Engine 1 owns pin 8, so engine 0 attempting to drive it raises a fault.
    dut.gpio_owner.value = 1 << 8
    await RisingEdge(dut.clk)
    await settle()
    assert int(dut.gpio_ownership_fault.value) == 1
