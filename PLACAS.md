# Dónde encontrar las placas

Los enlaces y precios de esta página se comprobaron el 2026-12-27 y pueden cambiar. Por qué se eligen estas placas, y qué placa conviene para cada parte del libro, se explica en el capítulo 12 («Placas de aficionado y cómo elegir»).

Cómo leer las tablas:

- **Página oficial**: la del fabricante de la placa o su documentación oficial (wiki o repositorio del proyecto).
- **Dónde comprar**: tienda del fabricante o distribuidor autorizado. Algunas placas genéricas solo se venden en mercados como AliExpress; para ellas no se enlaza ningún anuncio, solo el término de búsqueda.
- **Precio orientativo**: el que mostraba la página enlazada el 2026-12-27, en su moneda, sin convertir. Los distribuidores (DigiKey) suelen mostrar el precio sin IVA ni envío. Sin precio si la página no lo mostraba.
- **Herramientas**: «libre» es la cadena abierta de los capítulos 6 y 15 (yosys y nextpnr con la base de datos de cada familia); la otra, la del fabricante. Las ediciones gratuitas y sus límites están en [HERRAMIENTAS.md](HERRAMIENTAS.md).

## Económicas (hasta unos 160 €)

| Placa | FPGA | Herramientas | Página oficial | Dónde comprar | Precio orientativo |
|---|---|---|---|---|---|
| Sipeed Tang Nano 9K | Gowin GW1NR-9 (GW1NR-LV9QN88PC6/I5) | Libre: yosys + nextpnr-himbaechel (Apicula). Fabricante: Gowin EDA | [Sipeed Wiki](https://wiki.sipeed.com/hardware/en/tang/Tang-Nano-9K/Nano-9K.html) | [Tiendas oficiales de Sipeed](https://wiki.sipeed.com/en/store.html) (AliExpress, Taobao) | — |
| Sipeed Tang Nano 20K | Gowin GW2AR-18 (GW2AR-LV18QN88C8/I7) | Libre: yosys + nextpnr-himbaechel (Apicula). Fabricante: Gowin EDA | [Sipeed Wiki](https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html) | [Tiendas oficiales de Sipeed](https://wiki.sipeed.com/en/store.html) | — |
| Sipeed Tang Primer 25K | Gowin GW5A-25 (GW5A-LV25MG121) | Libre: yosys + nextpnr-himbaechel (Apicula). Fabricante: Gowin EDA | [Sipeed Wiki](https://wiki.sipeed.com/hardware/en/tang/tang-primer-25k/primer-25k.html) | [Tiendas oficiales de Sipeed](https://wiki.sipeed.com/en/store.html) | — |
| Sipeed Tang Mega 138K (Dock y Pro Dock) | Gowin GW5AST-138 (con RISC-V integrado) | Fabricante: Gowin EDA. Libre: Apicula, solo soporte inicial | [Sipeed Wiki: Dock](https://wiki.sipeed.com/hardware/en/tang/tang-mega-138k/mega-138k.html), [Pro Dock](https://wiki.sipeed.com/hardware/en/tang/tang-mega-138k/mega-138k-pro.html) | [Tiendas oficiales de Sipeed](https://wiki.sipeed.com/en/store.html) | — |
| Lattice iCEstick (ICE40HX1K-STICK-EVN) | Lattice iCE40HX1K | Libre: yosys + nextpnr-ice40 (IceStorm). Fabricante: iCEcube2 | [Lattice](https://www.latticesemi.com/icestick) | [DigiKey](https://www.digikey.es/es/products/detail/lattice-semiconductor-corporation/ICE40HX1K-STICK-EVN/4289604) | — (precio de DigiKey poco representativo) |
| iCEBreaker | Lattice iCE40UP5K | Libre: yosys + nextpnr-ice40 (IceStorm). Fabricante: Radiant | [Documentación iCEBreaker](https://docs.icebreaker-fpga.org/) | [Crowd Supply](https://www.crowdsupply.com/1bitsquared/icebreaker-fpga), [1BitSquared](https://1bitsquared.com/products/icebreaker) | 80 USD (Crowd Supply, en reserva, envío desde el 9-1-2027); 75,95 EUR (1BitSquared, agotada) |
| iCESugar-nano | Lattice iCE40LP1K | Libre: yosys + nextpnr-ice40 (IceStorm) | [GitHub (MuseLab)](https://github.com/wuxx/icesugar-nano) | [Tindie (MuseLab)](https://www.tindie.com/products/johnnywu/icesugar-nano/) | 19,00 USD (Tindie) |
| UPduino v3.1 | Lattice iCE40UP5K | Libre: yosys + nextpnr-ice40 (IceStorm). Fabricante: Radiant | [Documentación UPduino](https://upduino.readthedocs.io/) | [tinyVision.ai](https://tinyvision.ai/products/fpga-development-board-upduino-v3-1) | 34,95 EUR (agotada) |
| Colorlight i5 (v7.0) | Lattice ECP5 LFE5U-25F | Libre: yosys + nextpnr-ecp5 (Trellis); LiteX. Fabricante: Diamond | [Documentación comunitaria](https://github.com/wuxx/Colorlight-FPGA-Projects), [litex-boards](https://github.com/litex-hub/litex-boards) | Se vende en AliExpress y similares; busca por «Colorlight i5» (con o sin placa de extensión) | — |
| Colorlight 5A-75B | Lattice ECP5 LFE5U-25F (según versión) | Libre: yosys + nextpnr-ecp5 (Trellis). Fabricante: Diamond | [Documentación comunitaria (chubby75)](https://github.com/q3k/chubby75/tree/master/5a-75b) | Se vende en AliExpress y similares; busca por «Colorlight 5A-75B» | — |
| OrangeCrab | Lattice ECP5 LFE5U-25F o 85F | Libre: yosys + nextpnr-ecp5 (Trellis); LiteX | [Documentación OrangeCrab](https://orangecrab-fpga.github.io/orangecrab-hardware/) | [1BitSquared](https://1bitsquared.com/products/orangecrab): retirada | 112,95 EUR (último precio, retirada) |
| ULX3S | Lattice ECP5 LFE5U-12F o 85F | Libre: yosys + nextpnr-ecp5 (Trellis); LiteX. Fabricante: Diamond | [Radiona](https://radiona.org/ulx3s/) | [Crowd Supply](https://www.crowdsupply.com/radiona/ulx3s) | 155 USD (12F), 275 USD (85F) (Crowd Supply) |
| Digilent Cmod A7-35T | AMD Artix-7 XC7A35T | Vivado (edición Basic gratuita) | [Digilent Reference](https://digilent.com/reference/programmable-logic/cmod-a7/start) | [Digilent](https://digilent.com/shop/cmod-a7-35t-breadboardable-artix-7-fpga-module/) (enlaza a sus distribuidores) | 104,00 EUR (Digilent) |
| Digilent Arty S7 | AMD Spartan-7 XC7S25 o XC7S50 | Vivado (Basic) | [Digilent Reference](https://digilent.com/reference/programmable-logic/arty-s7/start) | [Digilent](https://digilent.com/shop/arty-s7-spartan-7-fpga-development-board/) | 124,00 EUR (Arty S7-25, Digilent) |
| Digilent Basys 3 | AMD Artix-7 XC7A35T | Vivado (Basic) | [Digilent Reference](https://digilent.com/reference/programmable-logic/basys-3/start) | [Digilent](https://digilent.com/shop/basys-3-amd-artix-7-fpga-trainer-board-recommended-for-introductory-users/) | 160,00 EUR (Digilent) |
| EBAZ4205 | AMD Zynq-7000 XC7Z010 | Vivado (Basic). Sin programador: pide un adaptador JTAG externo | [Documentación comunitaria](https://github.com/xjtuecho/EBAZ4205) | Placa de segunda mano (control de una máquina de minería retirada). Se vende en AliExpress y similares; busca por «EBAZ4205» | — |
| TUL PYNQ-Z2 | AMD Zynq-7000 XC7Z020 | Vivado (Basic); PYNQ | [Sparkle (fabricante actual)](https://www.sparkle-embedded.com.tw/en/PYNQ-Z2), [AMD University Program](https://www.amd.com/en/corporate/university-program/aup-boards/pynq-z2.html) | [AMD University Program](https://www.amd.com/en/corporate/university-program/aup-boards/pynq-z2.html) (remite a Sparkle) | 129,00 USD (AMD) |
| Terasic DE10-Lite | Intel MAX 10 10M50DAF484C7G | Quartus Prime Lite | [Terasic](https://www.terasic.com.tw/cgi-bin/page/archive.pl?Language=English&CategoryNo=234&No=1021) | [DigiKey](https://www.digikey.es/es/products/result?keywords=P0466) | 137,84 EUR (DigiKey) |
| Placas «core» EP4CE6 | Intel Cyclone IV EP4CE6E22C8N | Quartus Prime Lite. Sin programador: pide un USB-Blaster (o clon) | Sin documentación oficial de la placa; el chip: [Altera Cyclone IV](https://www.altera.com/products/fpga/cyclone-iv) | Se vende en AliExpress y similares; busca por «EP4CE6 core board» | — |
| Arrow AXC3000 | Altera Agilex 3 A3CY100BM16AE7S | Quartus Prime Pro | [Altera (ficha del kit)](https://www.altera.com/partners/offering/po-3367/axc3000), [wiki de Arrow](https://github.com/ArrowElectronics/Agilex-3/wiki) | Arrow, desde la [ficha de Altera](https://www.altera.com/partners/offering/po-3367/axc3000) | 149,00 USD (Arrow, según Altera) |
| Efinix Xyloni | Efinix Trion T8 (T8F81) | Efinity | [Efinix](https://www.efinixinc.com/products-devkits-xyloni.html) | [DigiKey](https://www.digikey.es/es/products/result?keywords=XYLONI) | 68,92 EUR (DigiKey) |
| Olimex GateMate A1-EVB | Cologne Chip GateMate CCGM1A1 | Libre: yosys + nextpnr-himbaechel (Peppercorn) | [Olimex](https://www.olimex.com/Products/FPGA/GateMate/GateMateA1-EVB/open-source-hardware) | [Olimex](https://www.olimex.com/Products/FPGA/GateMate/GateMateA1-EVB/open-source-hardware), [DigiKey](https://www.digikey.es/es/products/result?keywords=GATEMATEA1-EVB) | 50,00 EUR (Olimex); 56,60 EUR (DigiKey) |
| Microchip PolarFire SoC Discovery Kit (MPFS-DISCO-KIT) | Microchip PolarFire SoC MPFS095T | Libero SoC | [Microchip](https://www.microchip.com/en-us/development-tool/mpfs-disco-kit) | [DigiKey](https://www.digikey.es/es/products/detail/microchip-technology/MPFS-DISCO-KIT/22194301) | 128,88 EUR (DigiKey) |

## De referencia

| Placa | FPGA | Herramientas | Página oficial | Dónde comprar | Precio orientativo |
|---|---|---|---|---|---|
| AMD Kria KV260 Vision AI Starter Kit | Kria K26 SOM (Zynq UltraScale+ XCK26) | Vivado (Basic cubre los SOM Kria), Vitis, Vitis AI, PYNQ. Se vende sin fuente de alimentación | [AMD](https://www.amd.com/en/products/system-on-modules/kria/k26/kv260-vision-starter-kit.html) | [DigiKey](https://www.digikey.es/es/products/result?keywords=SK-KV260-G) | 249,00 USD (precio de catálogo de AMD); 283,04 EUR (DigiKey) |
| AMD Kria KR260 Robotics Starter Kit | Kria K26 SOM (XCK26) | Como la KV260; ROS 2. Sin fuente de alimentación | [AMD](https://www.amd.com/en/products/system-on-modules/kria/k26/kr260-robotics-starter-kit.html) | [DigiKey](https://www.digikey.es/es/products/result?keywords=SK-KR260-G) | 349,00 USD (AMD); 416,52 EUR (DigiKey) |
| AMD Kria KD240 Drives Starter Kit | Kria K24 SOM (XCK24) | Vivado (Basic), Vitis | [AMD](https://www.amd.com/en/products/system-on-modules/kria/k24/kd240-drives-starter-kit.html) | [DigiKey](https://www.digikey.es/es/products/detail/amd/SK-KD240-G/21183325) | 399,00 USD (AMD); 435,38 EUR (DigiKey) |
| Digilent Arty A7-100T | AMD Artix-7 XC7A100T | Vivado (Basic) | [Digilent Reference](https://digilent.com/reference/programmable-logic/arty-a7/start) | [Digilent](https://digilent.com/shop/arty-a7-100t-artix-7-fpga-development-board/) | 315,00 EUR (Digilent) |
| Digilent Zybo Z7-20 | AMD Zynq-7000 XC7Z020 | Vivado (Basic), Vitis, PYNQ | [Digilent Reference](https://digilent.com/reference/programmable-logic/zybo-z7/start) | [Digilent](https://digilent.com/shop/zybo-z7-zynq-7000-arm-fpga-soc-development-board/) (enlaza a DigiKey y Mouser) | 420,00 EUR (Zybo Z7-20, Digilent) |
| Terasic DE10-Nano | Intel Cyclone V SE 5CSEBA6U23I7 | Quartus Prime Lite | [Terasic](https://www.terasic.com.tw/cgi-bin/page/archive.pl?Language=English&CategoryNo=205&No=1046) | [DigiKey](https://www.digikey.es/es/products/detail/terasic-inc/P0496/6817231) | 219,73 EUR (DigiKey) |
| Avnet ZUBoard 1CG | AMD Zynq UltraScale+ XCZU1CG | Vivado (nivel Core, de pago: la edición Basic no cubre la ZU1) | [Avnet](https://www.avnet.com/americas/products/avnet-boards/avnet-board-families/zuboard-1cg) | [Avnet](https://www.avnet.com/americas/product/avnet-engineering-services/aes-zub-1cg-dk-g/evolve-54822506/) | 299,00 USD (Avnet) |
| Altera Agilex 3 FPGA and SoC C-Series Development Kit (DK-A3W135BM16AEA) | Altera Agilex 3 SoC, 135 kLE, con Cortex-A55 | Quartus Prime Pro | [Altera (kit anterior, con aviso de sustitución)](https://www.altera.com/products/devkit/po-2999/agilex-3-fpga-c-series-development-kit) | [DigiKey](https://www.digikey.es/es/products/detail/altera/DK-A3W135BM16AEA/27515774) | 718,58 EUR (DigiKey) |
| Efinix Titanium Ti60 F225 Development Kit | Efinix Titanium Ti60F225 | Efinity | [Efinix](https://www.efinixinc.com/products-devkits-titaniumti60f225.html) | [DigiKey](https://www.digikey.es/es/products/detail/efinix-inc/TI60F225C-DK/15672425): obsoleta, sustituta TI125F225C-DK | — |
| Microchip PolarFire SoC Icicle Kit (MPFS-ICICLE-KIT) | Microchip PolarFire SoC MPFS250T | Libero SoC | [Microchip](https://www.microchip.com/en-us/development-tool/mpfs-icicle-kit) | [DigiKey](https://www.digikey.es/es/products/result?keywords=MPFS-ICICLE-KIT) | 1.120,54 EUR (DigiKey) |

### Radio definida por software

| Placa | FPGA | Herramientas | Página oficial | Dónde comprar | Precio orientativo |
|---|---|---|---|---|---|
| Analog Devices ADALM-PLUTO | AMD Zynq-7000 XC7Z010 + transceptor AD9363 | Vivado (Basic) para el firmware; libiio, pyadi-iio y GNU Radio en el PC | [Wiki de Analog Devices](https://wiki.analog.com/university/tools/pluto) | [DigiKey](https://www.digikey.es/es/products/result?keywords=ADALM-PLUTO) | 232,78 EUR (DigiKey) |
| Nuand bladeRF 2.0 micro (xA4, xA9) | Intel Cyclone V (xA4 o xA9) + transceptor AD9361 | Quartus Prime (Cyclone V) | [Nuand](https://www.nuand.com/bladerf-2-0-micro/) | [Nuand: xA4](https://www.nuand.com/product/bladerf-xa4/), [xA9](https://www.nuand.com/product/bladerf-xa9/) | 540,00 USD (xA4), 860,00 USD (xA9) (Nuand) |
| RealDigital RFSoC 4x2 | AMD Zynq UltraScale+ RFSoC XCZU48DR | Vivado (nivel Core o superior: la edición Basic no cubre RFSoC), PYNQ | [Real Digital](https://www.realdigital.org/hardware/rfsoc-4x2), [AMD University Program](https://www.amd.com/en/corporate/university-program/aup-boards/rfsoc4x2.html) | [Real Digital](https://www.realdigital.org/hardware/rfsoc-4x2) (precio académico; uso comercial, bajo presupuesto) | 2.499,00 USD (precio académico) |

## Placas retiradas o sustituidas

- **OrangeCrab**: 1BitSquared la marca como retirada (*Discontinued*).
- **Arty A7-35T**: retirada por Digilent; queda la Arty A7-100T.
- **Altera Agilex 3 C-Series Development Kit DK-A3Y135BM16AEA** (solo FPGA): retirado según el aviso PDN2513; Altera remite al DK-A3W135BM16AEA, el de la tabla.
- **PolarFire SoC Icicle Kit MPFS-ICICLE-KIT-ES** (silicio de muestra): DigiKey lo da como no disponible y Microchip ofrece el MPFS-ICICLE-KIT, con silicio de producción.
- **Efinix Ti60 F225 Development Kit**: DigiKey lo da como obsoleto y propone el TI125F225C-DK.
- **Agotadas el 2026-12-27**, sin estar retiradas: iCEBreaker en 1BitSquared (Crowd Supply la tiene en reserva) y UPduino v3.1 en tinyVision.ai.
