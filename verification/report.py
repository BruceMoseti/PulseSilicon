"""Extract the acceptance evidence from a completed build."""

import json
import re
from hashlib import sha256
from pathlib import Path

build = Path("build")
fpga = json.loads((build / "fpga-report.json").read_text())
clock, = fpga["fmax"].values()
assert clock["achieved"] >= clock["constraint"]
route = (build / "asic-route.log").read_text()
violations = int(re.findall(r"Number of violations = (\d+)\.", route)[-1])
assert violations == 0
checks = (build / "physical-checks.log").read_text()
assert "LVS match: True" in checks
assert "ORFS BEOL/off-grid violations: 0" in checks

def metric(pattern):
    return float(re.search(pattern, route)[1])


print(json.dumps({
    "fpga": {
        "target": "iCEBreaker iCE40UP5K-SG48",
        "clock_mhz": clock["constraint"],
        "post_route_max_mhz": round(clock["achieved"], 4),
        "logic_cells": fpga["utilization"]["ICESTORM_LC"],
        "bitstream_sha256": sha256((build / "icebreaker.bin").read_bytes()).hexdigest(),
        "board_tested": False,
    },
    "asic": {
        "top": "stream_fifo",
        "pdk": "SKY130HD typical 1.80 V 25 C",
        "clock_period_ns": 20,
        "worst_setup_slack_ns": metric(r"worst slack max (\S+)"),
        "worst_hold_slack_ns": metric(r"worst slack min (\S+)"),
        "cell_area_um2": metric(r"Design area (\S+) um\^2"),
        "detailed_route_violations": violations,
        "extracted_parasitics": (build / "fifo.spef").stat().st_size > 0,
        "gds_sha256": sha256((build / "fifo-routed.gds").read_bytes()).hexdigest(),
        "orfs_beol_offgrid_violations": 0,
        "transistor_lvs_match": True,
        "foundry_signoff": False,
    },
}, indent=2))
