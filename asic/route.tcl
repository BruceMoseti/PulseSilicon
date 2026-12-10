set_thread_count 1
set pdk build/sky130hd
read_lef $pdk/sky130_fd_sc_hd.tlef
read_lef $pdk/sky130_fd_sc_hd_merged.lef
read_liberty $pdk/sky130_fd_sc_hd__tt_025C_1v80.lib
read_verilog build/fifo-mapped.v
link_design stream_fifo

create_clock -name core -period 20 [get_ports clk]
set_input_delay -clock core -max 2 [get_ports {reset in_valid in_data* out_ready}]
set_input_delay -clock core -min 0.5 [get_ports {reset in_valid in_data* out_ready}]
set_output_delay -clock core -max 2 [all_outputs]
set_output_delay -clock core -min 0 [all_outputs]
set_load 0.02 [all_outputs]
initialize_floorplan -die_area {0 0 100 100} -core_area {5 5 95 95} -site unithd
source $pdk/make_tracks.tcl
source $pdk/setRC.tcl
place_pins -hor_layers met3 -ver_layers met2
set_routing_layers -signal met1-met4 -clock met2-met4

add_global_connection -net VDD -pin_pattern {^(VPWR|VPB)$} -power
add_global_connection -net VSS -pin_pattern {^(VGND|VNB)$} -ground
global_connect
tapcell -distance 14 -tapcell_master sky130_fd_sc_hd__tapvpwrvgnd_1
set_voltage_domain -name CORE -power VDD -ground VSS
define_pdn_grid -name core -voltage_domains CORE -pins {met5}
add_pdn_stripe -grid core -layer met1 -width 0.48 -pitch 5.44 -offset 0 -followpins
add_pdn_stripe -grid core -layer met4 -width 1.6 -pitch 27.14 -offset 13.57
add_pdn_stripe -grid core -layer met5 -width 1.6 -pitch 27.2 -offset 13.6
add_pdn_connect -grid core -layers {met1 met4}
add_pdn_connect -grid core -layers {met4 met5}
pdngen

global_placement -density 0.50
detailed_placement
clock_tree_synthesis -root_buf sky130_fd_sc_hd__clkbuf_4 -buf_list {sky130_fd_sc_hd__clkbuf_2 sky130_fd_sc_hd__clkbuf_4}
detailed_placement
filler_placement {sky130_fd_sc_hd__fill_8 sky130_fd_sc_hd__fill_4 sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_1}
global_connect
set_propagated_clock [all_clocks]
global_route -guide_file build/fifo.guide
detailed_route -or_seed 42 -output_drc build/fifo-route-drc.rpt
if {![design_is_routed]} { error "FIFO has unrouted nets" }
if {[file size build/fifo-route-drc.rpt] != 0} { error "Detailed router reports violations" }
write_def build/fifo-routed.def
write_db build/fifo-routed.odb
write_cdl -include_fillers -masters $pdk/sky130hd.cdl build/fifo.cdl
set_extraction_rules_file $pdk/rcx_patterns.rules
extract_parasitics
write_spef build/fifo.spef
read_spef build/fifo.spef
report_worst_slack -max -digits 4
report_worst_slack -min -digits 4
report_design_area
