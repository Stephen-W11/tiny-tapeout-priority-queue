## How it works

This project implements a four-entry max-priority queue. Each stored item has
a 3-bit priority and a 3-bit payload. The queue compares all valid entries and
continuously presents the item with the highest priority. Larger priority
values are served first. Equal priorities use the lowest storage slot as a
deterministic tie break, so equal-priority items are not guaranteed to be
returned in first-in, first-out order.

The `push` and `pop` inputs are sampled on the rising edge of `clk` while `ena`
is high. A pop is processed before a push on the same edge. This lets a push
replace a removed item when the queue was full. A push while full and a pop
while empty are ignored. `rst_n` is an active-low asynchronous reset.

## How to test

The testbench resets the queue, inserts items with different priorities,
checks that the maximum priority is returned first, and exercises the empty,
full, invalid-operation, simultaneous pop/push, and disabled-design cases.
The Tiny Tapeout test workflow runs these checks with Cocotb and Icarus Verilog.

## External hardware

No external hardware is required for the logic. A Tiny Tapeout demo board or
compatible breakout is needed to interact with a fabricated chip.
