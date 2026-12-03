# SPDX-FileCopyrightText: © 2026
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, RisingEdge, Timer


def output_value(dut):
    return int(dut.uo_out.value)


async def issue(dut, command):
    dut.ui_in.value = command
    await RisingEdge(dut.clk)
    await Timer(1, unit="ns")
    dut.ui_in.value = 0


@cocotb.test()
async def test_priority_queue(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="us").start())

    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 2)
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)
    await Timer(1, unit="ns")

    assert output_value(dut) == 0b10000000

    # Insert priorities 2, 4, and 6. Priority 6 should be at the head.
    await issue(dut, 0b10010001)  # priority 2, data 1
    await issue(dut, 0b10100010)  # priority 4, data 2
    await issue(dut, 0b10110011)  # priority 6, data 3
    assert output_value(dut) == 0b00110011

    await issue(dut, 0b01000000)  # pop priority 6
    assert output_value(dut) == 0b00100010

    await issue(dut, 0b01000000)  # pop priority 4
    assert output_value(dut) == 0b00010001

    await issue(dut, 0b01000000)  # pop last entry
    assert output_value(dut) == 0b10000000

    await issue(dut, 0b01000000)  # pop on empty is ignored
    assert output_value(dut) == 0b10000000

    # Fill the queue and confirm an additional push is ignored.
    await issue(dut, 0b10000001)
    await issue(dut, 0b10001010)
    await issue(dut, 0b10010100)
    await issue(dut, 0b10100111)
    assert output_value(dut) == 0b01100111

    await issue(dut, 0b10111000)  # push on full is ignored
    assert output_value(dut) == 0b01100111

    # Pop then push in one cycle, replacing the removed head.
    await issue(dut, 0b11111000)
    assert output_value(dut) == 0b01111000

    # ena low freezes state even when the pop input is asserted.
    dut.ena.value = 0
    await issue(dut, 0b01000000)
    assert output_value(dut) == 0b01111000

    assert int(dut.uio_out.value) == 0
    assert int(dut.uio_oe.value) == 0
