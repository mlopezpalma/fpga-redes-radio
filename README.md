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

## Placas y herramientas

Dónde encontrar las placas FPGA económicas y de referencia, con precio orientativo, está en [PLACAS.md](PLACAS.md). Las herramientas que cita el libro, con su licencia y su descarga, están en [HERRAMIENTAS.md](HERRAMIENTAS.md). Los enlaces se comprobaron el 2026-12-27.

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

## Varias IP conectadas entre sí

En `sistemas/` hay cinco sistemas que unen IP del libro por AXI4-Stream, cada uno con su `sistema.yaml`, su diseño de bloques de la KV260 y un driver de ejemplo en `sw/main.c`:

| Sistema | Cadena | Capítulo |
|---|---|---|
| `S1-vision` | 33c-captura-dvp → 33b-mediana → 33a-sobel → 33d-centroide | 33 |
| `S2-audio` | 30b-pdm → 26a-fir → 31a-eco → 30c-sonometro | 31 |
| `S3-radio-qpsk` | 46a-mod-qpsk → 46b-demod-qpsk, en bucle | 46 |
| `S4-enlace-serie` | 36a-8b10b → 36b-alineador | 36 |
| `S5-uart-crc` | 34a-uart → 34c-crc | 34 |

```bash
~/.venvs/fpga/bin/python herramientas/sistema.py sistemas/S3-radio-qpsk --banco    # banco de la cadena contra los modelos
~/.venvs/fpga/bin/python herramientas/sistema.py sistemas/S3-radio-qpsk --vivado   # diseño de bloques, bitstream y XSA (Vivado 2024.2)
~/.venvs/fpga/bin/python herramientas/sistema.py sistemas/S3-radio-qpsk --c        # compila el driver contra las cabeceras de cada IP
```

## Prompts de IA

Los prompts de cada capítulo están en `ia/prompts/NN.json`: el del núcleo, el de la IP, el de la integración, el de cada ejercicio y el de los sistemas. Se probaron con qwen2.5-7b y llama3.1-8b en local (ollama), con 3 semillas y hasta 4 intentos, usando como juez el banco, `ip.py --banco`, Vivado o gcc:
- `ia/experimento.py` y `ia/experimento24.py` son los arneses;
- `ia/generado*/` guarda lo que escribió cada modelo en cada intento;
- `evidencia/ia24-experimento.json` y `evidencia/ia24-prompts.json` tienen los resultados.
