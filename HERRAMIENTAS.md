# Herramientas que usa el libro

Los enlaces, licencias y ediciones gratuitas de esta página se comprobaron el 2026-12-27 y pueden cambiar. Solo están las herramientas que cita el libro; el capítulo 6 («El flujo de diseño») explica cómo encajan, y cada capítulo de fabricante (13 a 16) explica la suya. Las placas están en [PLACAS.md](PLACAS.md).

Para instalar lo mínimo que piden los bancos de pruebas del repositorio (yosys, nextpnr, cocotb, Amaranth, Icarus Verilog y GHDL), sigue el [README](README.md).

## Del fabricante

| Herramienta | Para qué | Licencia / edición gratuita | Página oficial | Descarga |
|---|---|---|---|---|
| AMD Vivado | Síntesis, implementación y diseño de bloques para AMD (Artix-7, Zynq, Kria). El libro usa la 2024.2 | Desde la 2026.1, por niveles. **Basic**: 0 USD, licencia anual de renovación gratuita; cubre la serie 7 (incluido Zynq-7000), Spartan y Artix UltraScale+ y los SOM Kria. No cubre Zynq UltraScale+ ZU1–ZU7 (ZUBoard) ni RFSoC, que piden el nivel Core o superior, de pago | [AMD](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vivado.html), [niveles de licencia](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vivado/vivado-licensing-options.html) | [AMD](https://www.xilinx.com/support/download.html) |
| AMD Vitis HLS | Síntesis de alto nivel: de C++ a Verilog (capítulo 11, hls4ml) | Sin licencia para la síntesis y la simulación de C; compilar el RTL generado pide una licencia válida de Vivado. Los flujos de Vitis que llaman a Vivado necesitan su nivel de licencia | [AMD](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vitis/vitis-hls.html) | [AMD](https://www.xilinx.com/support/download.html) |
| AMD Vitis AI | Cuantificar y compilar redes para la DPU de la Kria | Apache-2.0. La IP de la DPU (DPUCZDX8G) tiene licencia de AMD y se descarga aparte | [AMD](https://www.amd.com/en/products/software/vitis-ai.html), [documentación](https://xilinx.github.io/Vitis-AI/) | [GitHub](https://github.com/Xilinx/Vitis-AI) |
| PYNQ | Python y Jupyter en el Zynq: cargar el bitstream y mover datos con DMA | BSD-3-Clause | [PYNQ](https://www.pynq.io/) | [Imágenes por placa](https://www.pynq.io/boards.html), [GitHub](https://github.com/Xilinx/PYNQ/releases) |
| Altera Quartus Prime Lite | Síntesis e implementación para Intel/Altera de gama baja (MAX 10, Cyclone IV y V); Platform Designer | Edición Lite gratuita; la página de descarga ofrece la 25.1. Agilex 3 va con Quartus Prime Pro | [Altera](https://www.altera.com/downloads/fpga-development-tools/quartus-prime-lite-current) | [Altera](https://www.altera.com/downloads/fpga-development-tools/quartus-prime-lite-current) |
| Lattice Radiant | Herramienta actual de Lattice (iCE40 UltraPlus, Nexus) | Licencia gratuita para iCE40 UltraPlus, Certus-NX, CrossLink-NX, MachXO4 y parte de MachXO5-NX; Avant, CertusPro-NX y Certus-N2 van por suscripción | [Lattice](https://www.latticesemi.com/LatticeRadiant), [licencias](https://www.latticesemi.com/Support/Licensing) | [Lattice](https://www.latticesemi.com/LatticeRadiant) (pide cuenta) |
| Lattice Diamond | Herramienta anterior de Lattice; la que cubre la ECP5 | Gratuita para ECP5U (LFE5U), MachXO2 y MachXO3; ECP5UM y ECP5-5G van por suscripción | [Lattice](https://www.latticesemi.com/latticediamond), [licencias](https://www.latticesemi.com/Support/Licensing) | [Lattice](https://www.latticesemi.com/latticediamond) (pide cuenta) |
| Gowin EDA | Síntesis e implementación para Gowin (placas Tang de Sipeed) | **Education**: gratuita, con menos dispositivos e IP. **Standard**: con licencia que se pide a Gowin | [Gowin](https://www.gowinsemi.com/en/support/home/), [guía de Sipeed](https://en.wiki.sipeed.com/hardware/en/tang/common-doc/get_started/install-the-ide.html) | [Gowin](https://www.gowinsemi.com/en/support/download_eda/), [licencia](https://www.gowinsemi.com/en/support/license/) |
| Efinix Efinity | Síntesis e implementación para Efinix (Trion, Titanium) | Licencia gratuita, con cuenta de soporte de Efinix | [Efinix](https://www.efinixinc.com/products-efinity.html) | [Efinix](https://www.efinixinc.com/products-efinity.html) (con cuenta) |
| Microchip Libero SoC | Síntesis e implementación para PolarFire y PolarFire SoC | Licencia gratuita bajo petición (*Request Free License*); qué dispositivos cubre, en la guía de licencias de la misma página. Versión vista: 2026.1 | [Microchip](https://www.microchip.com/en-us/products/fpgas-and-plds/fpga-and-soc-design-tools/fpga/libero-software-later-versions) | [Microchip](https://www.microchip.com/en-us/products/fpgas-and-plds/fpga-and-soc-design-tools/fpga/libero-software-later-versions) |

## Libres: síntesis, colocación y rutado, carga

| Herramienta | Para qué | Licencia / edición gratuita | Página oficial | Descarga |
|---|---|---|---|---|
| Yosys | Síntesis abierta (iCE40, ECP5, Gowin, GateMate) y base de SymbiYosys | ISC | [YosysHQ](https://yosyshq.net/yosys/) | [GitHub](https://github.com/YosysHQ/yosys/releases) |
| nextpnr | Colocación y rutado abiertos: nextpnr-ice40, nextpnr-ecp5, nextpnr-himbaechel (Gowin, GateMate) | ISC | [GitHub](https://github.com/YosysHQ/nextpnr) | [GitHub](https://github.com/YosysHQ/nextpnr) |
| YoWASP | Yosys y nextpnr empaquetados en WebAssembly e instalables con `pip` (los usa el README) | ISC. Los repositorios de GitHub están archivados, pero los paquetes de PyPI siguen publicándose (yowasp-yosys, 2026-12-16) | [YoWASP](https://yowasp.org/) | [PyPI](https://pypi.org/project/yowasp-yosys/) |
| openFPGALoader | Cargar el bitstream por JTAG o USB en casi cualquier placa | Apache-2.0 | [Documentación](https://trabucayre.github.io/openFPGALoader/) | [GitHub](https://github.com/trabucayre/openFPGALoader/releases) |
| Project Apicula | Formato del bitstream de Gowin y su base de datos para nextpnr | MIT | [GitHub](https://github.com/YosysHQ/apicula) | [GitHub](https://github.com/YosysHQ/apicula) |
| Project Trellis | Formato del bitstream de la ECP5 | ISC | [Documentación](https://prjtrellis.readthedocs.io/) | [GitHub](https://github.com/YosysHQ/prjtrellis) |
| Project IceStorm | Formato del bitstream de la iCE40 | ISC | [Documentación](https://prjicestorm.readthedocs.io/) | [GitHub](https://github.com/YosysHQ/icestorm) |
| Project Oxide | Formato del bitstream de Lattice Nexus | ISC | [GitHub](https://github.com/gatecat/prjoxide) | [GitHub](https://github.com/gatecat/prjoxide) |

## Simulación y verificación

| Herramienta | Para qué | Licencia / edición gratuita | Página oficial | Descarga |
|---|---|---|---|---|
| Icarus Verilog | Simulador de Verilog de los bancos del libro | GPL-2.0 | [Documentación](https://steveicarus.github.io/iverilog/) | [GitHub](https://github.com/steveicarus/iverilog/releases) |
| GHDL | Simulador de VHDL | GPL-2.0 | [Documentación](https://ghdl.github.io/ghdl/) | [GitHub](https://github.com/ghdl/ghdl/releases) |
| Verilator | Compila Verilog a C++ para simular rápido | LGPL-3.0 | [Veripool](https://verilator.org/) | [GitHub](https://github.com/verilator/verilator/releases) |
| cocotb | Bancos de prueba en Python, comunes a todos los diseños | BSD-3-Clause | [cocotb](https://www.cocotb.org/) | [Instalación](https://docs.cocotb.org/en/stable/install.html) |
| SymbiYosys (sby) | Verificación formal sobre Yosys (capítulo 9) | ISC | [Documentación](https://yosyshq.readthedocs.io/projects/sby/en/latest/) | [GitHub](https://github.com/YosysHQ/sby) |

## HDL desde Python, Scala y Haskell; SoC

| Herramienta | Para qué | Licencia / edición gratuita | Página oficial | Descarga |
|---|---|---|---|---|
| Amaranth | HDL en Python (10a) | BSD-2-Clause | [Documentación](https://amaranth-lang.org/docs/amaranth/) | [Instalación](https://amaranth-lang.org/docs/amaranth/latest/install.html) |
| MyHDL | HDL en Python (10b) | LGPL-2.1 | [MyHDL](https://www.myhdl.org/) | [Instalación](https://www.myhdl.org/start/installation.html) |
| SpinalHDL | HDL en Scala (10c) | Núcleo LGPL, biblioteca MIT | [Documentación](https://spinalhdl.github.io/SpinalDoc-RTD/) | [Primeros pasos](https://spinalhdl.github.io/SpinalDoc-RTD/master/SpinalHDL/Getting%20Started/index.html) |
| Chisel | HDL en Scala (10d); genera Verilog con firtool, del proyecto CIRCT | Apache-2.0; CIRCT, Apache-2.0 con excepciones de LLVM | [Chisel](https://www.chisel-lang.org/), [CIRCT](https://circt.llvm.org/) | [Instalación](https://www.chisel-lang.org/docs/installation), [firtool](https://github.com/llvm/circt/releases) |
| Clash | HDL en Haskell | BSD de 2 cláusulas | [Clash](https://clash-lang.org/) | [Instalación](https://clash-lang.org/install/) |
| Migen | HDL en Python sobre el que está escrito LiteX | BSD de 2 cláusulas. Repositorio archivado en GitHub | [M-Labs](https://m-labs.hk/migen) | [GitHub](https://github.com/m-labs/migen) |
| LiteX | Construir un SoC (CPU, buses, periféricos) y descripciones de placa | BSD-2-Clause | [GitHub](https://github.com/enjoy-digital/litex), [placas](https://github.com/litex-hub/litex-boards) | [GitHub](https://github.com/enjoy-digital/litex) |
| FuseSoC | Gestor de paquetes y de construcción para HDL | BSD-2-Clause | [Documentación](https://fusesoc.readthedocs.io/) | [GitHub](https://github.com/olofk/fusesoc) |

## IA y radio

| Herramienta | Para qué | Licencia / edición gratuita | Página oficial | Descarga |
|---|---|---|---|---|
| hls4ml | Convertir una red pequeña en un circuito vía HLS | Apache-2.0 | [Documentación](https://fastmachinelearning.org/hls4ml/) | [Instalación](https://fastmachinelearning.org/hls4ml/intro/setup.html) |
| FINN | Compilador de redes cuantificadas a flujo de datos en FPGA | BSD-3-Clause | [FINN](https://xilinx.github.io/finn/) | [Inicio rápido](https://xilinx.github.io/finn/quickstart) |
| Brevitas | Capas cuantificadas para PyTorch (entrada de FINN) | BSD de 3 cláusulas | [Documentación](https://xilinx.github.io/brevitas/) | [GitHub](https://github.com/Xilinx/brevitas) |
| ollama | Ejecutar en local los modelos de lenguaje de los experimentos de `ia/` | MIT | [ollama](https://ollama.com/) | [ollama](https://ollama.com/download) |
| GNU Radio | Procesado de señal con bloques en el PC; bloques PlutoSDR Source y Sink | GPL-3.0 | [GNU Radio](https://www.gnuradio.org/) | [Instalación](https://wiki.gnuradio.org/index.php?title=InstallingGR) |
| libiio | Biblioteca para hablar con la ADALM-PLUTO y otros equipos IIO | LGPL-2.1 | [Documentación](https://analogdevicesinc.github.io/libiio/) | [GitHub](https://github.com/analogdevicesinc/libiio/releases) |
| pyadi-iio | Interfaz en Python para la Pluto sobre libiio | BSD de 3 cláusulas (Analog Devices) | [Documentación](https://analogdevicesinc.github.io/pyadi-iio/) | [GitHub](https://github.com/analogdevicesinc/pyadi-iio) |
| plutosdr-fw | Firmware oficial de la ADALM-PLUTO | Varias licencias según el componente | [GitHub](https://github.com/analogdevicesinc/plutosdr-fw) | [GitHub](https://github.com/analogdevicesinc/plutosdr-fw/releases) |
