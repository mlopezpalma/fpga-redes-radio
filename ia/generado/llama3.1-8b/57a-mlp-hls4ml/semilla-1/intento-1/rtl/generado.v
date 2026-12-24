import json
from pathlib import Path

import numpy as np
from hls4ml import _config
from hls4ml.model_zoo import pytorch_to_hls

# Cargar la red neuronal de PyTorch
model = torch.load("path/to/model.pth")

# Generar el código Verilog y el archivo JSON con los pesos
hls_config = {
    "io_parallel": True,
    "resource": "Resource",
    "ReuseFactor": 8,
    "target": "xck26-sfvc784-2LV-c"
}
hls_model = pytorch_to_hls(model, hls_config)
hls_model.compile()
print(hls_model.code)

# Guardar el archivo JSON con los pesos
pesos = hls_model.get_weights()
with open("rtl/pesos.json", "w") as f:
    json.dump(pesos, f)
