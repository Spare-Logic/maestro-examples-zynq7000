import cocotb
from cocotb.handle import LogicObject
from cocotb.triggers import RisingEdge


class Blinky:
    def __init__(self, dut, clk: LogicObject, led: LogicObject):
        self.dut = dut
        self.clk = clk
        self.led = led

    async def cycles_until_toggle(self, timeout: int = 10_000) -> int:
        start = self.led.value
        for n in range(1, timeout + 1):
            await RisingEdge(self.clk)
            if self.led.value != start:
                return n
        raise TimeoutError(f"led_o did not toggle within {timeout} cycles")

    @property
    def value(self):
        return self.led.value
