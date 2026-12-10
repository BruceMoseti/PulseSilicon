"""Fetch only the files needed from a pinned ORFS SKY130HD platform."""

import hashlib
import subprocess
from pathlib import Path

BASE = "https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/122fe36e0a435d654791eea9ac736360b24ab3b3/flow/"
FILES = {
    "platforms/sky130hd/lef/sky130_fd_sc_hd.tlef": "8e99b4e8b016db0713029ebcae6b2cc2aedd9c2c49682e2f23521dd0b1a2085e",
    "platforms/sky130hd/lef/sky130_fd_sc_hd_merged.lef": "44180aaa0068b1fcb0789f128b090304c01ad48f511d3f7afa66c90b3e176ec5",
    "platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib": "ec0e1067a35c8bf20b11e58d1e8ac53326067e4dac84a125cc1b917a3518d0d9",
    "platforms/sky130hd/gds/sky130_fd_sc_hd.gds": "15240e34c50e42419336c0f3f498aaeac1e1e403c62134c0eee088225b69dc13",
    "platforms/sky130hd/make_tracks.tcl": "b4b280f0d5f3d52007e2531d2abd74d7f4aa600ceb9fffdf3041c781fe82ad8c",
    "platforms/sky130hd/setRC.tcl": "6aeade350bf498177ea61506db8849a064a71848b05c18ad6a6e1fc5d62c962a",
    "platforms/sky130hs/rcx_patterns.rules": "d5bd9b1077ceac9929416abca272a6d52e51cd9a575453a31d129817bb286476",
    "platforms/sky130hd/cdl/sky130hd.cdl": "7fe13f045cdab9574e977a7c7cb02c3a4fb3f1db39cbd6ff11047fc8e0542107",
    "platforms/sky130hd/drc/sky130hd_drc.py": "6668d7523c5ec82c30b151dbacb5c7ebcf4c71ce74a699bcd5f565f5e58c4e94",
    "platforms/sky130hd/lvs/sky130hd_lvs.py": "2535f660bffacb5fd0873dbfe81ddaf807e7bef8ca7878c2214a6df97057ecdb",
    "util/klayout_drc.py": "8a63ccb4b9890e46bc6762862901477a487f01e1593a37b2289afe9042f0cee4",
    "util/klayout_lvs.py": "b65059dfd5475e5c2f01d37357a9a4f935674c20fc90a81d7266364a5d3bf129",
}

if __name__ == "__main__":
    target = Path("build/sky130hd")
    target.mkdir(parents=True, exist_ok=True)
    for source, expected in FILES.items():
        dest = target / Path(source).name
        exists = dest.exists()
        data = dest.read_bytes() if exists else subprocess.check_output(
            ["curl", "-fsSL", "--max-time", "30", BASE + source]
        )
        if hashlib.sha256(data).hexdigest() != expected:
            raise SystemExit(f"SKY130HD input checksum mismatch: {source}")
        if not exists:
            with dest.open("xb") as output:
                output.write(data)
