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
