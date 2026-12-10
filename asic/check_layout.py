"""Run the pinned ORFS BEOL/off-grid checks and transistor-level LVS."""

import sys
from pathlib import Path

root = Path("build")
pdk = root / "sky130hd"
sys.path.insert(0, str(pdk.resolve()))

import klayout_drc as drc
import klayout_lvs as lvs

gds = str(root / "fifo-routed.gds")
deck = drc.load_deck(pdk / "sky130hd_drc.py")
checks = drc.Deck(gds, str(root / "fifo-beol.lyrdb"), deck.DESCRIPTION, mode=deck.MODE, threads=deck.THREADS)
deck.drc(checks)
checks.write()
count = checks.rdb.num_items()
print(f"ORFS BEOL/off-grid violations: {count}")

cdl = root / "fifo-with-cells.cdl"
cdl.write_bytes((pdk / "sky130hd.cdl").read_bytes() + b"\n" + (root / "fifo.cdl").read_bytes())
deck = drc.load_deck(pdk / "sky130hd_lvs.py")
checks = lvs.LvsDeck(gds, str(root / "fifo.lvsdb"), str(cdl), "stream_fifo", threads=deck.THREADS)
matched = deck.lvs(checks)
checks.write()
print(f"LVS match: {matched}")
if count or not matched:
    raise SystemExit("Layout verification failed; see build/physical-checks.log and the report databases")
