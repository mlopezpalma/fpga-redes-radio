"""hls4ml 1.3 + Vitis HLS 2024.2 sobre la red 64-16-10 de 57a (y la 784-32-10 de 53a) para el K26.

  ~/.venvs/fpga/bin/python hdl/57a-mlp-hls4ml/hls/genera.py QUE      (desde repo/)

QUE:
  exactitud  modelo en enteros para W = 3…16 bits y comprobación bit a bit contra la
             simulación en C de hls4ml (hm.predict) en varios W → evidencia/57-exactitud.json
  rf         csynth con W = 8 y ReuseFactor 1…64, estrategias Latency y Resource
             → evidencia/57-hls-rf.json
  bits       csynth con R = 1 y W = 4…16 → evidencia/57-hls-bits.json
  central    W = 8, R = RF_CENTRAL: csynth, copia el Verilog y el VHDL a rtl/hls/, escribe
             rtl/pesos.json (enteros) y evidencia/57-hls-central.json
  mlp48      la red de 53a (pesos enteros de sus .hex) con 8 multiplicadores
             → evidencia/57-hls-mlp48.json
  variante DIR W R   como central, pero en el diseño DIR (soluciones)
Una síntesis cada vez (la máquina es compartida). Lo que sale es la estimación de csynth de
Vitis HLS, no la de Vivado rutado ni la de la placa.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from fractions import Fraction
from pathlib import Path

import numpy as np

HLS = Path(__file__).resolve().parent
DISENO = HLS.parent
REPO = DISENO.parents[1]
sys.path.insert(0, str(DISENO))
import modelo  # noqa: E402

CONSTR = REPO / ".construccion" / "57-hls4ml"
EVID = REPO / "evidencia"
PARTE = "xck26-sfvc784-2LV-c"
VITIS = "/tools/Xilinx2/Vitis_HLS/2024.2"
PERIODO_NS = 5            # 200 MHz, el valor por defecto de hls4ml
RF_CENTRAL = 8


# ---------------------------------------------------------------- la red y su configuración
def red_torch(npz=HLS / "red_float.npz"):
    import torch

    class Red(torch.nn.Module):
        def __init__(s, n0, n1, n2):
            super().__init__()
            s.fc1, s.relu1, s.fc2 = torch.nn.Linear(n0, n1), torch.nn.ReLU(), torch.nn.Linear(n1, n2)

        def forward(s, x):
            return s.fc2(s.relu1(s.fc1(x)))

    d = np.load(npz)
    n1, n0 = d["W1"].shape
    m = Red(n0, n1, d["W2"].shape[0])
    with torch.no_grad():
        for capa, w, b in ((m.fc1, "W1", "b1"), (m.fc2, "W2", "b2")):
            capa.weight[:] = torch.tensor(d[w])
            capa.bias[:] = torch.tensor(d[b])
    return m


def config(m, n0, tipos, rf, estrategia):
    """tipos: entrada, pesos, acumuladores y salida de la ReLU (h)."""
    import hls4ml
    cfg = hls4ml.utils.config_from_pytorch_model(
        m, input_shape=(n0,), granularity="name", backend="Vitis",
        default_reuse_factor=rf)
    cfg["Model"]["Strategy"] = estrategia
    ln = cfg["LayerName"]
    ln["x"]["Precision"]["result"] = tipos["x"]
    for capa, w, acc in (("fc1", "w1", "acc1"), ("fc2", "w2", "acc2")):
        p = ln[capa]["Precision"]
        p["weight"] = tipos[w]
        p["bias"] = tipos.get("b" + w[1:], tipos[w])
        p["accum"] = p["result"] = tipos[acc]
        ln[capa]["ReuseFactor"] = rf
        ln[capa]["Strategy"] = estrategia
    ln["relu1"]["Precision"]["result"] = tipos["h"]
    return cfg


def tipos_51(W):
    """Tipos de 57a con W bits en pesos y activaciones. Acumuladores exactos:
    F = Fx + Fw, I = Ix + Iw + ceil(log2(N + 1))."""
    fx, fw, fh = 4, W - 3, W - 4          # bits fraccionarios de x, w y h
    return {"x": "ap_ufixed<5,1>",                       # píxel/16
            "w1": f"ap_fixed<{W},3,AP_RND,AP_SAT>",      # redondeo
            "w2": f"ap_fixed<{W},3,AP_RND,AP_SAT>",
            "h": f"ap_ufixed<{W},4,AP_TRN,AP_SAT>",      # trunca y satura
            "acc1": f"ap_fixed<{11 + fx + fw},11>",      # 1 + 3 + 7
            "acc2": f"ap_fixed<{12 + fh + fw},12>"}      # 4 + 3 + 5


def proyecto(nombre, tipos, rf=1, estrategia="Latency", compila=False,
             npz=HLS / "red_float.npz"):
    import hls4ml
    d = CONSTR / nombre
    if d.exists():
        shutil.rmtree(d)
    m = red_torch(npz)
    cfg = config(m, m.fc1.in_features, tipos, rf, estrategia)
    hm = hls4ml.converters.convert_from_pytorch_model(
        m, hls_config=cfg, output_dir=str(d), backend="Vitis", part=PARTE,
        clock_period=PERIODO_NS, io_type="io_parallel")
    if compila:
        hm.compile()          # simulación en C: hm.predict()
    else:
        hm.write()
    return hm, d


# ---------------------------------------------------------------- pesos enteros
def _txt(d, nombre):
    return [s.strip() for s in (d / "firmware" / "weights" / f"{nombre}.txt").read_text().split(",")
            if s.strip()]


def frac(tipo):
    w, i = map(int, re.search(r"<\s*(-?\d+)\s*,\s*(-?\d+)", tipo).groups())
    return w, w - i


def a_entero(dec, tipo):
    """El número decimal que escribe hls4ml, convertido como lo hace ap_fixed<W,I,AP_RND,AP_SAT>:
    redondeo al más cercano (los empates hacia +∞) y saturación."""
    w, f = frac(tipo)
    v = Fraction(dec) * (1 << f) + Fraction(1, 2)
    n = v.numerator // v.denominator
    return max(-(1 << (w - 1)), min((1 << (w - 1)) - 1, n))


def pesos_enteros(d, tipos, n0, n1, n2, estrategia="Latency"):
    """Lee los .txt del proyecto y devuelve el diccionario de rtl/pesos.json."""
    _, fx = frac(tipos["x"])
    _, f1 = frac(tipos["w1"])
    _, f2 = frac(tipos["w2"])
    wh, fh = frac(tipos["h"])
    _, fa1 = frac(tipos["acc1"])
    _, fa2 = frac(tipos["acc2"])
    assert fa1 == fx + f1 and fa2 == fh + f2, "acumuladores inexactos"
    W1 = [a_entero(v, tipos["w1"]) for v in _txt(d, "w2")]
    b1 = [a_entero(v, tipos["w1"]) for v in _txt(d, "b2")]
    W2 = [a_entero(v, tipos["w2"]) for v in _txt(d, "w4")]
    b2 = [a_entero(v, tipos["w2"]) for v in _txt(d, "b4")]
    # hls4ml guarda W como [entrada][salida] aplanado (w[i*n_out + j]); con la estrategia
    # Resource la traspone antes de escribirla: [salida][entrada]
    if estrategia == "Resource":
        W1 = np.array(W1).reshape(n1, n0).tolist()
        W2 = np.array(W2).reshape(n2, n1).tolist()
    else:
        W1 = np.array(W1).reshape(n0, n1).T.tolist()
        W2 = np.array(W2).reshape(n1, n2).T.tolist()
    return {"tipos": tipos, "W1": W1, "b1": b1, "W2": W2, "b2": b2,
            "desp_b1": fa1 - f1, "desp_h": fa1 - fh, "bits_h": wh, "desp_b2": fa2 - f2,
            "frac_x": fx, "frac_z": fa2, "bits_z": frac(tipos["acc2"])[0]}


# ---------------------------------------------------------------- Vitis HLS
def sintetiza(d, cosim=False):
    (d / "build_opt.tcl").write_text(
        "array set opt {\n reset 1\n csim 0\n synth 1\n cosim %d\n validation 0\n export 0\n"
        " vsynth 0\n fifo_opt 0\n}\n" % int(cosim))
    t0 = time.time()
    p = subprocess.run(f"source {VITIS}/settings64.sh && vitis_hls -f build_prj.tcl", shell=True,
                       cwd=d, executable="/bin/bash", capture_output=True, text=True, timeout=7200)
    (d / "salida.log").write_text(p.stdout + p.stderr)
    r = informe(d / "myproject_prj" / "solution1")
    r["segundos"] = round(time.time() - t0, 1)
    r["codigo"] = p.returncode
    avisos = [l for l in p.stdout.splitlines()
              if re.search(r"HLS 200-88[05]|II Violation|Unable to schedule|HLS 214-", l)]
    r["avisos"] = [re.sub(r"\s+", " ", a)[:200] for a in avisos[:5]]
    return r


def _num(e, k):
    v = e.findtext(k) if e is not None else None
    try:
        return int(v)
    except (TypeError, ValueError):
        try:
            return float(v)
        except (TypeError, ValueError):
            return v


def informe(sol):
    xml = sol / "syn" / "report" / "csynth.xml"
    if not xml.exists():
        return {"error": "sin csynth.xml"}
    raiz = ET.parse(xml).getroot()
    pe = raiz.find("PerformanceEstimates")
    lat = pe.find("SummaryOfOverallLatency")
    rec = raiz.find("AreaEstimates/Resources")
    r = {"latencia_ciclos": _num(lat, "Best-caseLatency"), "latencia_peor": _num(lat, "Worst-caseLatency"),
         "intervalo": _num(lat, "Interval-min"), "intervalo_max": _num(lat, "Interval-max"),
         "periodo_estimado_ns": float(pe.find("SummaryOfTimingAnalysis").findtext("EstimatedClockPeriod")),
         "recursos": {k.lower(): _num(rec, k) for k in ["LUT", "FF", "DSP", "BRAM_18K", "URAM"]}}
    # submódulos (una función por capa): latencia, intervalo y recursos de cada uno
    capas = {}
    for f in sorted((sol / "syn" / "report").glob("*_csynth.xml")):
        if f.name == "csynth.xml":
            continue
        try:
            e = ET.parse(f).getroot()
        except ET.ParseError:
            continue
        l = e.find("PerformanceEstimates/SummaryOfOverallLatency")
        rr = e.find("AreaEstimates/Resources")
        if l is None or rr is None:
            continue
        capas[f.name.replace("_csynth.xml", "")] = {
            "latencia": _num(l, "Best-caseLatency"), "intervalo": _num(l, "Interval-min"),
            "recursos": {k.lower(): _num(rr, k) for k in ["LUT", "FF", "DSP", "BRAM_18K"]}}
    r["capas"] = capas
    r["modulos"] = sorted(f.stem for f in (sol / "syn" / "verilog").glob("*.v"))
    return r


# ---------------------------------------------------------------- experimentos
def _guarda(nombre, datos):
    datos["fecha"] = time.strftime("%Y-%m-%d")
    datos["vitis_hls"] = "2024.2"
    import hls4ml
    datos["hls4ml"] = hls4ml.__version__
    (EVID / f"{nombre}.json").write_text(json.dumps(datos, indent=1, ensure_ascii=False) + "\n")


def exactitud():
    d = np.load(HLS / "red_float.npz")
    Xp, yp = d["Xp"], d["yp"]
    pix = np.rint(Xp * 16).astype(np.int64)
    res = {"prec_float": float(((np.maximum(Xp @ d["W1"].T + d["b1"], 0) @ d["W2"].T + d["b2"])
                                .argmax(1) == yp).mean()), "por_bits": {}}
    for W in range(4, 17):
        compila = W in (4, 6, 8, 12)
        hm, dd = proyecto(f"exact-w{W}", tipos_51(W), compila=compila)
        p = pesos_enteros(dd, tipos_51(W), 64, 16, 10)
        clase, z, h = modelo.red(pix, p)
        zf = np.maximum(Xp @ d["W1"].T + d["b1"], 0) @ d["W2"].T + d["b2"]
        ez = z / 2.0 ** p["frac_z"] - zf
        e = {"prec": float((clase == yp).mean()), "err_z_rms": float(np.sqrt((ez ** 2).mean())),
             "err_z_media": float(ez.mean()), "cambia_clase": int((clase != zf.argmax(1)).sum()),
             "ceros_w1": int((np.array(p["W1"]) == 0).sum()), "ceros_w2": int((np.array(p["W2"]) == 0).sum()),
             "h_sat": float((h == (1 << p["bits_h"]) - 1).mean()), "h_cero": float((h == 0).mean())}
        if compila:
            yh = hm.predict(np.ascontiguousarray(Xp))
            zh = np.rint(np.asarray(yh) * (1 << p["frac_z"])).astype(np.int64)
            e["iguales_hls4ml"] = int((zh == z).all(axis=1).sum())
        res["por_bits"][W] = e
        print(W, e, flush=True)
    res["n_prueba"] = int(len(yp))
    _guarda("57-exactitud", res)


def rf():
    res = {}
    for est, rfs in (("Latency", (1, 2, 4, 8, 16, 32, 64)), ("Resource", (2, 4, 8, 16, 32, 64))):
        for r in rfs:
            nombre = f"rf-{est.lower()}-{r}"
            _, dd = proyecto(nombre, tipos_51(8), rf=r, estrategia=est)
            res[nombre] = sintetiza(dd)
            res[nombre].update({"rf": r, "estrategia": est, "W": 8})
            print(nombre, res[nombre]["latencia_ciclos"], res[nombre]["intervalo"], res[nombre]["recursos"],
                  res[nombre]["segundos"], flush=True)
            _guarda("57-hls-rf", dict(res))


def bits():
    res = {}
    for W in (4, 6, 8, 10, 12, 16):
        nombre = f"bits-w{W}"
        _, dd = proyecto(nombre, tipos_51(W), rf=1)
        res[nombre] = sintetiza(dd)
        res[nombre].update({"rf": 1, "estrategia": "Latency", "W": W})
        print(nombre, res[nombre]["latencia_ciclos"], res[nombre]["intervalo"], res[nombre]["recursos"],
              res[nombre]["segundos"], flush=True)
        _guarda("57-hls-bits", dict(res))


def central(diseno=DISENO, W=8, r=RF_CENTRAL, evid="57-hls-central", estrategia="Resource"):
    nombre = f"central-{diseno.name}"
    tipos = tipos_51(W)
    _, dd = proyecto(nombre, tipos, rf=r, estrategia=estrategia)
    p = pesos_enteros(dd, tipos, 64, 16, 10, estrategia)
    p.update({"W": W, "rf": r})
    (diseno / "rtl").mkdir(exist_ok=True)
    (diseno / "rtl" / "pesos.json").write_text(json.dumps(p) + "\n")
    res = sintetiza(dd)
    res.update({"rf": r, "W": W, "estrategia": estrategia})
    sol = dd / "myproject_prj" / "solution1"
    destino = diseno / "rtl" / "hls"
    if destino.exists():
        shutil.rmtree(destino)
    destino.mkdir(parents=True)
    for viejo in (diseno / "rtl").glob("rom*.hex"):
        viejo.unlink()
    # las ROM de pesos: el .dat de $readmemh pasa a rtl/romN.hex (el banco copia rtl/*.hex)
    roms = {f.name: f"rom{k}.hex" for k, f in enumerate(sorted((sol / "syn" / "verilog").glob("*.dat")))}
    for dat, hexa in roms.items():
        shutil.copy(sol / "syn" / "verilog" / dat, diseno / "rtl" / hexa)
    for leng in ("verilog", "vhdl"):
        for f in sorted((sol / "syn" / leng).glob("*")):
            if f.suffix in (".v", ".vhd"):
                texto = f.read_text()
                for dat, hexa in roms.items():
                    texto = texto.replace(f"./{dat}", hexa)
                if f.suffix == ".vhd":
                    texto = retoca_vhdl(texto)
                (destino / f.name).write_text(texto)
    res["rtl"] = sorted(f.name for f in destino.iterdir())
    _guarda(evid, res)
    escribe_yaml(diseno, res["rtl"])
    p["ii"] = res["intervalo"]            # el banco comprueba este intervalo
    (diseno / "rtl" / "pesos.json").write_text(json.dumps(p) + "\n")
    print(json.dumps({k: v for k, v in res.items() if k not in ("capas", "rtl", "modulos")}))


def retoca_vhdl(texto):
    """Dos retoques mecánicos para que GHDL (--std=08, sin -fsynopsys) acepte el VHDL de Vitis HLS,
    sin cambiar su comportamiento: std_logic_unsigned → numeric_std, y el case con constantes
    genéricas del multiplexor (no son «locally static») → una cadena if/elsif equivalente."""
    texto = re.sub(r"use IEEE\.std_logic_(unsigned|arith)\.all;[ \t]*\n", "", texto, flags=re.I)
    texto = re.sub(r"(use IEEE\.std_logic_1164\.all;)[ \t]*\n(?!use IEEE\.numeric_std)",
                   r"\1\nuse IEEE.numeric_std.all;\n", texto, flags=re.I)
    texto = re.sub(r"conv_integer\(([\w]+)\)", r"to_integer(unsigned(\1))", texto, flags=re.I)
    m = re.search(r"case sel is\n(.*?)end case;", texto, flags=re.S)
    if m:
        ramas = re.findall(r"when (CASE\d+) =>\s*\n\s*dout_tmp <= (\w+);", m.group(1))
        otro = re.search(r"when others =>\s*\n\s*dout_tmp <= (\w+);", m.group(1)).group(1)
        cadena = "".join(f"        {'if' if k == 0 else 'elsif'} sel = {c} then\n            dout_tmp <= {d};\n"
                         for k, (c, d) in enumerate(ramas))
        texto = texto[:m.start()] + cadena.lstrip() + f"        else\n            dout_tmp <= {otro};\n" \
            "        end if;" + texto[m.end():]
    return texto


def escribe_yaml(diseno, rtl):
    """fpga.yaml: primero los submódulos, luego myproject y el envoltorio (GHDL analiza en orden)."""
    def lista(ext):
        subs = sorted(f for f in rtl if f.endswith(ext) and f != "myproject" + ext)
        return [f"rtl/hls/{f}" for f in subs] + [f"rtl/hls/myproject{ext}", f"rtl/mlp_hls4ml{ext}"]
    y = diseno / "fpga.yaml"
    viejo = y.read_text() if y.exists() else ""
    resto = "".join(l + "\n" for l in viejo.splitlines()
                    if re.match(r"^(pruebas|frecuencia_mhz|vivado_mhz|familias):", l))
    y.write_text("top: mlp_hls4ml\nreloj: clk\nverilog:\n" + "".join(f"  - {f}\n" for f in lista(".v"))
                 + "vhdl:\n" + "".join(f"  - {f}\n" for f in lista(".vhd")) + resto)


def mlp48():
    """La red de 53a con los mismos enteros: x píxel 0..255, W1 int8 a escala 2^-S1 (la ReLU
    hace el >> S1), h ap_ufixed<8,8> saturado, W2 int8. Resource y ReuseFactor = 784·32/8."""
    import importlib.util
    spec = importlib.util.spec_from_file_location("modelo48", REPO / "hdl" / "53a-mlp-mnist" / "modelo.py")
    m48 = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m48)
    W1, b1, S1, W2, b2 = m48.cargar_pesos(REPO / "hdl" / "53a-mlp-mnist" / "rtl", m48.P)
    sc = 2.0 ** -S1
    npz = CONSTR / "red48.npz"
    CONSTR.mkdir(parents=True, exist_ok=True)
    np.savez(npz, W1=np.asarray(W1, float) * sc, b1=np.asarray(b1, float) * sc,
             W2=np.asarray(W2, float), b2=np.asarray(b2, float))
    tipos = {"x": "ap_ufixed<8,8>", "w1": f"ap_fixed<8,{8 - S1}>", "b1": f"ap_fixed<32,{32 - S1}>",
             "acc1": f"ap_fixed<32,{32 - S1}>", "h": "ap_ufixed<8,8,AP_TRN,AP_SAT>",
             "w2": "ap_fixed<8,8>", "b2": "ap_fixed<32,32>", "acc2": "ap_fixed<32,32>"}
    res = {"S1": int(S1), "tipos": tipos}
    for r in (3136, 784):
        nombre = f"mlp48-rf{r}"
        _, dd = proyecto(nombre, tipos, rf=r, estrategia="Resource", npz=npz)
        res[nombre] = sintetiza(dd)
        res[nombre]["rf"] = r
        print(nombre, res[nombre]["latencia_ciclos"], res[nombre]["intervalo"], res[nombre]["recursos"],
              res[nombre]["segundos"], flush=True)
        _guarda("57-hls-mlp48", dict(res))


def mlp48_comprueba(n=500):
    """La simulación en C de hls4ml de la red de 53a frente a su modelo en enteros: mismos logits."""
    import importlib.util
    mods = {}
    for nom in ("modelo", "mnist"):
        spec = importlib.util.spec_from_file_location(nom + "48", REPO / "hdl" / "53a-mlp-mnist" / f"{nom}.py")
        mods[nom] = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mods[nom])
    ev = json.loads((EVID / "57-hls-mlp48.json").read_text())
    hm, _ = proyecto("mlp48-c", ev["tipos"], rf=3136, estrategia="Resource", npz=CONSTR / "red48.npz",
                     compila=True)
    X, y = mods["mnist"].cargar("test")
    X = np.asarray(X[:n], np.int64).reshape(n, -1)
    _, _, z, _ = mods["modelo"].inferencia(X)
    zh = np.rint(np.asarray(hm.predict(np.ascontiguousarray(X.astype(np.float64))))).astype(np.int64)
    ev["iguales_53a"] = int((zh == z).all(axis=1).sum())
    ev["comparadas_53a"] = n
    (EVID / "57-hls-mlp48.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n")
    print("iguales", ev["iguales_53a"], "de", n)


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else ""
    if que == "variante":
        central(REPO / sys.argv[2], int(sys.argv[3]), int(sys.argv[4]),
                evid=f"57-hls-{Path(sys.argv[2]).name}")
    else:
        {"exactitud": exactitud, "rf": rf, "bits": bits, "central": central, "mlp48": mlp48,
         "mlp48c": mlp48_comprueba}[que]()
