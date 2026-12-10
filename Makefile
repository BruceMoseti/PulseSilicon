PYTHON ?= python3
RTL := rtl/stream_fifo.sv rtl/book.sv

.PHONY: test formal fpga asic

build:
	mkdir -p build

test: | build
	$(PYTHON) verification/vectors.py > build/vectors.txt
	iverilog -g2012 -s book_tb -o build/book_tb $(RTL) verification/book_tb.sv
	vvp build/book_tb
	iverilog -g2012 -s uart_tb -o build/uart_tb $(RTL) rtl/uart.sv fpga/icebreaker.sv verification/uart_tb.sv
	vvp build/uart_tb

formal: | build
	sby -t -d build/fifo verification/fifo.sby

build/icebreaker.json: $(RTL) rtl/uart.sv fpga/icebreaker.sv | build
	yosys -Q -ql build/fpga-synth.log -p 'read_verilog -sv $^; synth_ice40 -top icebreaker -json $@'

build/icebreaker.asc: build/icebreaker.json fpga/icebreaker.pcf
	nextpnr-ice40 --up5k --package sg48 --freq 12 --seed 42 --json $< --pcf fpga/icebreaker.pcf --asc $@ --report build/fpga-report.json --log build/fpga-route.log -q

build/icebreaker.bin: build/icebreaker.asc
	icepack $< $@

fpga: build/icebreaker.bin

asic: | build
	$(PYTHON) asic/fetch_cells.py
	yosys -Q -ql build/asic-synth.log -s asic/synth.ys
	openroad -no_init -exit asic/route.tcl > build/asic-route.log
	$(PYTHON) asic/stream_gds.py
	$(PYTHON) asic/check_layout.py > build/physical-checks.log
