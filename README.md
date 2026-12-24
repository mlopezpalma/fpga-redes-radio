# FPGA para redes neuronales y radio digital — código

Diseños en Verilog y VHDL del libro *FPGA para redes neuronales y radio digital*, de M López Palma. Licencia MIT.

## Instalación (Linux, macOS o Windows con Python 3.10 o posterior)

```bash
python -m venv ~/.venvs/fpga
~/.venvs/fpga/bin/pip install yowasp-yosys yowasp-nextpnr-ice40 yowasp-nextpnr-ecp5 \
    yowasp-nextpnr-himbaechel-gowin cocotb amaranth numpy scipy matplotlib pyyaml pytest
```

Además hacen falta Icarus Verilog y GHDL (`sudo apt install iverilog ghdl` en Debian y Ubuntu).

## Pasar el banco a un diseño

```bash
cd repo
~/.venvs/fpga/bin/python herramientas/banco.py hdl/43a-nco
~/.venvs/fpga/bin/python herramientas/banco.py --todo
```

El banco simula cada diseño contra su modelo en Python, lo sintetiza en ocho familias de FPGA y deja el resultado en `evidencia/`.

## Medidas en placa

Lo que falta comprobar en una placa o con la herramienta del fabricante está en [MEDIDAS.md](MEDIDAS.md). Las erratas y las medidas nuevas se publican aquí.

## Cada diseño como IP

Cada carpeta de `hdl/` lleva un `ip.yaml` con sus registros, flujos, interrupciones y señales externas. A partir de él, `herramientas/ip.py` escribe en `hdl/<diseño>/ip/` todo lo necesario:
- los envoltorios AXI4-Lite y AXI4-Stream, Avalon-MM y Avalon-ST, y Wishbone;
- el driver en C;
- el IP-XACT;
- el Tcl de empaquetado para Vivado;
- el `_hw.tcl` de Platform Designer y la clase de LiteX.

```bash
~/.venvs/fpga/bin/python herramientas/ip.py hdl/26a-fir            # genera la IP
~/.venvs/fpga/bin/python herramientas/ip.py hdl/26a-fir --banco    # banco por los tres buses
~/.venvs/fpga/bin/python herramientas/ip_vivado.py hdl/26a-fir     # empaqueta y valida en un diseño de bloques de la KV260 (Vivado)
```

Los diseños de bloques del capítulo 22 y de la DPU (`hdl/22a-registrador-adc/vivado/`, `hdl/58b-dpu-kv260/vivado/`) se construyen con Vivado 2024.2. La IP de la DPU (DPUCZDX8G) tiene licencia de AMD y no está en este repositorio: hay que descargarla de AMD e indicar su ruta en la variable `DPU_IP`.
