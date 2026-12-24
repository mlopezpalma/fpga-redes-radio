"""La red de 56a en Brevitas, exportada a QONNX (la entrada de FINN) y comprobada.

1. Construye en Brevitas la misma red 784-128-10 binaria: QuantIdentity binaria a la
   entrada, QuantLinear con pesos de 1 bit, BatchNorm1d y QuantIdentity binaria.
2. Le carga los pesos latentes y la BN que dejó entrena.py (red_float.npz).
3. Compara su clase con la de modelo.red (la red plegada en umbrales) en las 10 000
   imágenes de prueba de MNIST.
4. Exporta a QONNX (brevitas.export.export_qonnx), ejecuta el ONNX con qonnx y vuelve a
   comparar en 1000 imágenes.
Escribe brevitas/bnn.onnx y brevitas/resultado.json.
Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/56a-bnn/brevitas_exporta.py
(necesita torch, brevitas y qonnx: pip install torch brevitas qonnx)
"""
import json
import sys
from importlib.metadata import version
from pathlib import Path

import numpy as np
import torch
from torch import nn
from brevitas.nn import QuantIdentity, QuantLinear
from brevitas.quant import SignedBinaryActPerTensorConst, SignedBinaryWeightPerTensorConst
from brevitas.export import export_qonnx

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
sys.path.append(str(AQUI.parent / "53a-mlp-mnist"))
import modelo  # noqa: E402
import mnist  # noqa: E402

N1 = modelo.N1
EPS = 1e-4                      # el de entrena.py


class PesoBinario(SignedBinaryWeightPerTensorConst):
    scaling_const = 1.0         # ±1 (la escala por defecto es 0,1)


class RedBinaria(nn.Module):
    def __init__(self, n0=784, n1=N1, n2=10):
        super().__init__()
        self.ent = QuantIdentity(act_quant=SignedBinaryActPerTensorConst)
        self.fc1 = QuantLinear(n0, n1, bias=False,
                               weight_quant=PesoBinario)
        self.bn1 = nn.BatchNorm1d(n1, eps=EPS)
        self.act1 = QuantIdentity(act_quant=SignedBinaryActPerTensorConst)
        self.fc2 = QuantLinear(n1, n2, bias=False,
                               weight_quant=PesoBinario)

    def forward(self, x):            # x = píxel − 127,5: el signo es «píxel ≥ 128»
        return self.fc2(self.act1(self.bn1(self.fc1(self.ent(x)))))


def main():
    d = np.load(AQUI / "red_float.npz")
    red = RedBinaria().eval()
    with torch.no_grad():
        red.fc1.weight.copy_(torch.tensor(d[f"W1_{N1}"]))
        red.fc2.weight.copy_(torch.tensor(d[f"W2_{N1}"]))
        red.bn1.weight.copy_(torch.tensor(d[f"g_{N1}"]))
        red.bn1.bias.copy_(torch.tensor(d[f"be_{N1}"]))
        red.bn1.running_mean.copy_(torch.tensor(d[f"mu_{N1}"]))
        red.bn1.running_var.copy_(torch.tensor(d[f"sd_{N1}"] ** 2 - EPS))
    X8, y = mnist.cargar("test")
    x = torch.tensor(X8.astype(np.float32) - 127.5)
    with torch.no_grad():
        clase_t = red(x).argmax(1).numpy()
    clase_m = modelo.inferencia(X8)[0]
    res = {"versiones": {p: version(p) for p in ("torch", "brevitas", "qonnx", "onnx")},
           "n_prueba": len(y), "prec_brevitas": float(np.mean(clase_t == y)),
           "prec_modelo": float(np.mean(clase_m == y)),
           "coinciden_brevitas_modelo": int(np.sum(clase_t == clase_m))}

    (AQUI / "brevitas").mkdir(exist_ok=True)
    onnx_f = AQUI / "brevitas" / "bnn.onnx"
    export_qonnx(red, input_t=x[:1], export_path=str(onnx_f))
    from qonnx.core.modelwrapper import ModelWrapper
    from qonnx.core.onnx_exec import execute_onnx
    from qonnx.util.cleanup import cleanup_model
    m = cleanup_model(ModelWrapper(str(onnx_f)))
    m.save(str(onnx_f))
    ent, sal = m.graph.input[0].name, m.graph.output[0].name
    n = 1000
    clase_q = np.array([int(np.argmax(execute_onnx(m, {ent: x[i:i + 1].numpy()})[sal]))
                        for i in range(n)])
    res.update({"nodos_qonnx": [nd.op_type for nd in m.graph.node],
                "bytes_onnx": onnx_f.stat().st_size, "n_qonnx": n,
                "coinciden_qonnx_modelo": int(np.sum(clase_q == clase_m[:n]))})
    (AQUI / "brevitas" / "resultado.json").write_text(
        json.dumps(res, indent=1, ensure_ascii=False) + "\n")
    print(json.dumps(res, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
