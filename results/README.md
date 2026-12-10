# Implementation artifacts

- `icebreaker.bin`: bitstream for iCEBreaker iCE40UP5K-SG48, routed at 12 MHz.
- `fifo-routed.gds`: SKY130HD FIFO layout, including placed standard cells,
  power routing and signal routing.
- `implementation.json`: routing metrics, physical check results and SHA-256
  hashes for the two binary artifacts. Regenerate with `make fpga asic` and
  `python verification/report.py` from the repository root.

The GDS embeds unmodified standard cell layouts from the [SKY130HD library](https://github.com/google/skywater-pdk-libs-sky130_fd_sc_hd).
Copyright 2020 The SkyWater PDK Authors; the embedded cell layouts are
distributed under [Apache License 2.0](SKY130HD-LICENSE.txt). The checksum-pinned
inputs used by OpenROAD, including the upstream cell GDS and report decks,
are enumerated in [`asic/fetch_cells.py`](../asic/fetch_cells.py).
