# Tiny Tapeout Priority Queue

This design is a four-entry max-priority queue for the Tiny Tapeout GF180
Verilog template. Each entry stores a 3-bit priority and a 3-bit payload.
Larger priority values are returned first. The current head is available on
the outputs at all times.

## Pin mapping

| Pin | Meaning |
| --- | --- |
| `ui_in[7]` | Push request |
| `ui_in[6]` | Pop request |
| `ui_in[5:3]` | Priority for the pushed item |
| `ui_in[2:0]` | Payload for the pushed item |
| `uo_out[7]` | Queue empty |
| `uo_out[6]` | Queue full |
| `uo_out[5:3]` | Priority at the head |
| `uo_out[2:0]` | Payload at the head |
| `uio_*` | Unused, configured as inputs |

Commands are sampled on the rising edge of `clk` when `ena` is high. A pop is
processed before a simultaneous push, so a new entry can replace the head when
the queue was full. A push while full and a pop while empty are ignored. Equal
priorities use storage slot order as a deterministic tie break and are not
guaranteed to be FIFO ordered.

Project metadata is in `info.yaml`, design documentation is in `docs/info.md`,
and the Tiny Tapeout Cocotb regression is in `test/test.py`. The separate
`test/priority_queue_tb.v` file is a self-checking Verilog testbench for manual
simulation.

The project author in `info.yaml` currently matches the GitHub repository
owner. Update it if the project should use a different author name.
