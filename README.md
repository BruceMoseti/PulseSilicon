# PulseSilicon

A streaming RTL accelerator for signed, price-weighted order-book imbalance.
How do you keep a running risk measure correct when messages are duplicated,
the downstream interface stalls, or a sequence number wraps?

## Design

The book has eight fixed-price slots, four per side. A request sets the
absolute quantity in one slot. The accelerator subtracts the old contribution
and adds the new one; the software reference recomputes all eight terms from
scratch. This is a bounded experiment, not an exchange protocol or matching engine.

| Interface | Little-endian format |
| --- | --- |
| Request, 4 bytes | 16-bit sequence, 8-bit slot, 8-bit quantity |
| Reply, 6 bytes | Echoed sequence, 8-bit status, signed 24-bit imbalance |

The first sequence after reset is zero. Status `0` accepts the update, `1`
rejects a sequence mismatch, `2` rejects an invalid slot, and `3` rejects a
repeat of the last accepted sequence. Rejected commands leave the book unchanged.
The score is `sum(bid price * quantity) - sum(ask price * quantity)`, using
prices `100 + slot` in integer ticks. A two-entry FIFO holds replies under
backpressure. State only changes on a ready/valid transfer.

## Evidence

| Check | Result |
| --- | --- |
| Book simulation | 70,000 replies match the independent model, including 16-bit wrap and 13,025 stalled output cycles |
| UART simulation | Byte-exact replies after normal updates, a duplicate and a reset |
| Formal | ABC PDR proves the default 8-bit FIFO equivalent to a two-item reference queue for arbitrary transfers after reset |
| FPGA implementation | iCE40UP5K bitstream routes at the board's 12 MHz constraint; 803 of 5,280 cells used |
| ASIC experiment | The FIFO routes in SKY130HD with extracted SPEF, a GDSII layout, zero ORFS back-end/off-grid DRC markers and a transistor-level LVS match |

[Implementation artifacts](results/README.md) include the bitstream and GDSII.
The [machine-readable report](results/implementation.json) separates the
constraint from the post-route estimate. At a 20 ns typical-corner
constraint the FIFO has +16.6676 ns worst setup slack and +0.2686 ns worst hold
slack. The ASIC flow covers one block, not the FPGA top. The open DRC deck
does not enable front-end rules; this is not foundry signoff, multi-corner
closure or fabricated silicon.
The FPGA was not programmed on a physical board in this run.

## Reproduce

Install the OSS CAD Suite (`yosys`, `iverilog`, `nextpnr-ice40`, `icepack`, `sby`),
Python 3.12 and `make`. The recorded run uses the
[2026-12-10 CAD suite](https://github.com/YosysHQ/oss-cad-suite-build/releases/tag/2026-12-10).

```sh
make test formal fpga
python -m pip install lln-openroad==26.4.post5 klayout==0.30.14
make asic
python verification/report.py
```

`make fpga` produces `build/icebreaker.bin` and a nextpnr report. `make asic`
downloads checksum-pinned ORFS SKY130HD files and produces `build/fifo-routed.def`,
`build/fifo-routed.gds`, `build/fifo.spef`, `build/fifo-beol.lyrdb` and
`build/fifo.lvsdb`. The source, bitstream and routed layout are independent
deliverables: the GDS targets a standard-cell library and does not program the FPGA.

For board validation, load the bitstream on an
[iCEBreaker](https://github.com/icebreaker-fpga/icebreaker-verilog-examples/blob/main/icebreaker/icebreaker.pcf)
and connect via its USB UART. Install `pyserial==3.5` and run
`python -m fpga.check_board SERIAL_PORT`. The harness resets the sequence by
asking you to press the reset button, then checks 256 replies against the
reference. The UART uses one request at a time at 115200 8N1; it does not
implement Ethernet, DMA, or streaming resynchronization after a dropped byte.
