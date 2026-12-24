#!/bin/sh
# Bitstream de la Tang Nano 9K con la cadena abierta (yosys, nextpnr y Apicula).
# Uso, desde esta carpeta: sh construye.sh   → led.fs; se carga con: openFPGALoader -b tangnano9k led.fs
set -e
yowasp-yosys -q -p "read_verilog ../rtl/led_respira.v tang_nano_9k.v; \
    synth_gowin -top tang_nano_9k -json red.json"
yowasp-nextpnr-himbaechel-gowin --json red.json --write rutado.json \
    --device GW1NR-LV9QN88PC6/I5 --vopt family=GW1N-9C \
    --vopt cst=tang_nano_9k.cst --freq 27 2> nextpnr.log
gowin_pack -d GW1N-9C -o led.fs rutado.json
grep -E "Max frequency|LUT4|DFF" nextpnr.log | tail -4
