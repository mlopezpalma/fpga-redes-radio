# Recursos de las partes de AMD instaladas con Vivado (capítulo 13): una línea por parte.
foreach p {xc7z010clg400-1 xc7z020clg400-1 xczu1cg-sbva484-1-e xck26-sfvc784-2LV-c} {
    set q [get_parts $p]
    puts "PARTE|$p|[get_property ARCHITECTURE_FULL_NAME $q]|[get_property LUT_ELEMENTS $q]|\
[get_property FLIPFLOPS $q]|[get_property BLOCK_RAMS $q]|[get_property DSP $q]|\
[get_property ULTRA_RAMS $q]"
}
