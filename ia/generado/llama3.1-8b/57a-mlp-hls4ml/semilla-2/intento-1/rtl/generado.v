import json
from pathlib import Path

# Carga los pesos y desplazamientos de la red
p = modelo.carga()

# Define el tipo de datos para cada capa
ap_ufixed_5_1 = "ap_ufixed<5,1>"
ap_fixed_8_3 = "ap_fixed<8,3,AP_RND,AP_SAT>"
ap_fixed_20_11 = "ap_fixed<20,11>"
ap_fixed_21_12 = "ap_fixed<21,12>"
ap_ufixed_8_4 = "ap_ufixed<8,4,AP_TRN,AP_SAT>"

# Define las entradas y salidas de cada capa
entrada = f"{ap_ufixed_5_1} x[{64-1}:0]"
pesos = f"{ap_fixed_8_3} W2[{10-1}:0,{16-1}:0]"
sesgos = f"{ap_fixed_8_3} b2[{10-1}:0]"
acumulador = f"{ap_fixed_20_11} a1[{16-1}:0]"
acumulador_saida = f"{ap_fixed_21_12} h[{16-1}:0]"

# Define la red neuronal
red = [
    # Capa de entrada
    f"module capa_entrada (",
    f"  input {entrada},",
    f"  output reg {acumulador});",
    f"endmodule",

    # Capa de pesos y sesgos
    f"module capa_pesos_sesgos (",
    f"  input {pesos},",
    f"  input {sesgos},",
    f"  output reg {acumulador});",
    f"endmodule",

    # Capa de ReLU
    f"module capa_relu (",
    f"  input {acumulador_saida},",
    f"  output reg {acumulador_saida});",
    f"endmodule"
]

# Define la red neuronal completa
red_completa = [
    # Capa de entrada
    f"module capa_entrada (",
    f"  input {entrada},",
    f"  output reg {acumulador});",
    f"endmodule",

    # Capa de pesos y sesgos
    f"module capa_pesos_sesgos (",
    f"  input {pesos},",
    f"  input {sesgos},",
    f"  output reg {acumulador});",
    f"endmodule",

    # Capa de ReLU
    f"module capa_relu (",
    f"  input {acumulador_saida},",
    f"  output reg {acumulador_saida});",
    f"endmodule"
]

# Define el archivo rtl/pesos.json con los pesos y desplazamientos
pesos_json = {
    "W1": [p["W1"]],
    "b1": [p["b1"]],
    "desp_b1": p["desp_b1"],
    "bits_h": p["bits_h"],
    "W2": [p["W2"]],
    "b2": [p["b2"]],
    "desp_b2": p["desp_b2"]
}

# Escribe el archivo rtl/pesos.json
with open("rtl/pesos.json", "w") as f:
    json.dump(pesos_json, f)

# Define la red neuronal en Verilog
verilog = "\n".join(red_completa)

# Escribe el archivo tb/test_mlp.v de Vitis HLS
with open("tb/test_mlp.v", "w") as f:
    f.write(verilog)
