from typing import cast

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge
from cocotb.handle import LogicObject, Immediate

from blinky import Blinky


class TB:
    def __init__(self, dut, period_ns: int):
        self.dut = dut
        self.period_ns = period_ns

        self.clk = cast(LogicObject, dut.clk_i)
        self.rst_ni = cast(LogicObject, dut.rst_ni)

        self.blinky = Blinky(dut, self.clk, cast(LogicObject, dut.led_o))
        self.half_period = int(dut.CLOCK_HZ.value) // (2 * int(dut.BLINK_HZ.value))

    async def start(self):
        self.clk.set(Immediate(0))
        self.set_reset(False)

        cocotb.start_soon(Clock(self.clk, self.period_ns, unit="ns").start())

        await self.clock_n(10)
        self.set_reset(True)

    async def clock_n(self, n: int):
        for _ in range(n):
            await RisingEdge(self.clk)

    def set_reset(self, value: bool):
        self.rst_ni.set(Immediate(int(value)))


@cocotb.test()
async def test_init(dut):
    tb = TB(dut, 10)
    await tb.start()

    assert tb.blinky.value == 0


@cocotb.test()
async def test_toggles(dut):
    tb = TB(dut, 10)
    await tb.start()

    # First toggle includes reset-release alignment; measure the following ones.
    await tb.blinky.cycles_until_toggle()
    for _ in range(3):
        assert await tb.blinky.cycles_until_toggle() == tb.half_period
