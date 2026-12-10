"""Merge the routed DEF geometry with SKY130HD cell layouts."""

from pathlib import Path

import klayout.db as db

root = Path("build")
pdk = root / "sky130hd"
options = db.LoadLayoutOptions()
cfg = options.lefdef_config
cfg.read_lef_with_def = True
cfg.lef_files = [str((pdk / name).resolve()) for name in ("sky130_fd_sc_hd.tlef", "sky130_fd_sc_hd_merged.lef")]
cfg.produce_cell_outlines = False
cfg.produce_labels = True
cfg.pins_datatype = 16
cfg.labels_datatype = 5
layer_map = db.LayerMap()
for name, number in {"li1": 67, "met1": 68, "met2": 69, "met3": 70, "met4": 71, "met5": 72}.items():
    layer_map.map(f"{name} : {number}/20", number)
    layer_map.map(f"{name}.pin : {number}/16", 300 + number)
    layer_map.map(f"{name}.label : {number}/5", 400 + number)
cfg.pins_suffix = ".pin"
cfg.labels_suffix = ".label"
for name, number in {"mcon": 67, "via": 68, "via2": 69, "via3": 70, "via4": 71}.items():
    layer_map.map(f"{name} : {number}/44", 100 + number)
cfg.layer_map = layer_map
cfg.create_other_layers = False
options.lefdef_config = cfg

routed = db.Layout()
routed.read(str(root / "fifo-routed.def"), options)
cells = db.Layout()
cells.read(str(pdk / "sky130_fd_sc_hd.gds"))
top = routed.cell("stream_fifo")
if top is None or top.is_empty():
    raise SystemExit("routed top cell is missing or empty")
for number in range(67, 73):
    pin_layer = routed.find_layer(number, 16)
    if pin_layer is not None:
        # DEF pin ports are conducting metal as well as GDS pin markers.
        drawing = routed.layer(number, 20)
        for pin in top.shapes(pin_layer).each():
            top.shapes(drawing).insert(pin)
by_name = {routed.cell(index).name: routed.cell(index) for index in top.each_child_cell()}
standard = [name for name in by_name if name.startswith("sky130_fd_sc_hd__")]
if not standard or not any(not top.shapes(index).is_empty() for index in routed.layer_indexes()):
    raise SystemExit("DEF import omitted cells or routing")
for name in standard:
    source = cells.cell(name)
    if source is None:
        raise SystemExit(f"missing GDS cell: {name}")
    cell = by_name[name]
    cell.clear()
    cell.copy_tree(source)
via_layer = routed.find_layer(68, 44)
if via_layer is None or top.begin_shapes_rec(via_layer).at_end():
    raise SystemExit("GDS is missing routed via geometry")
save = db.SaveLayoutOptions()
save.gds2_write_timestamps = False
routed.write(str(root / "fifo-routed.gds"), save)
print(f"GDS top cell: {top.name}; {len(standard)} standard-cell masters")
