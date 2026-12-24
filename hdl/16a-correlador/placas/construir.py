"""Experimentos de 16a-correlador en las Tang Nano con la cadena abierta (capítulo 16).

    ~/.venvs/fpga/bin/python hdl/16a-correlador/placas/construir.py placas   # bitstreams .fs de la 9K y la 20K
    ~/.venvs/fpga/bin/python hdl/16a-correlador/placas/construir.py bits     # una LUT4 y sus 16 bits en el .fs
    ~/.venvs/fpga/bin/python hdl/16a-correlador/placas/construir.py rent     # regla de Rent de varios diseños

«placas»: yosys → nextpnr-himbaechel-gowin → gowin_pack (Apicula), con las patillas de cada placa.
«bits»: el mismo circuito de una sola LUT4 con 17 INIT distintos; compara los .fs bit a bit.
«rent»: biparte recursivamente la red de cada diseño (síntesis para Gowin) y cuenta terminales.
Todo se guarda en evidencia/16a-placas.json, evidencia/16a-bits.json y evidencia/16a-rent.json;
los bitstreams, en .construccion/16a-placas/.
"""
from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
DISENO = AQUI.parent
REPO = DISENO.parents[1]
sys.path.insert(0, str(DISENO))
import modelo  # noqa: E402

BIN = Path(sys.executable).parent
SALIDA = REPO / ".construccion" / "16a-placas"
EVID = REPO / "evidencia"
ARRANQUE = REPO / "hdl" / "06a-barrido" / "placas" / "arranque.v"   # el reset de arranque de 06a

PLACAS = {
    "tang_nano_9k": {"top": "top_tang_nano_9k", "cst": "tang_nano_9k.cst",
                     "device": "GW1NR-LV9QN88PC6/I5", "family": "GW1N-9C"},
    "tang_nano_20k": {"top": "top_correlador", "cst": "tang_nano_20k.cst",
                      "device": "GW2AR-LV18QN88C8/I7", "family": "GW2A-18C"},
}


def ejecutar(orden, cwd, tiempo=1800):
    entorno = dict(os.environ, PATH=f"{BIN}:{os.environ.get('PATH', '')}")
    t0 = time.time()
    p = subprocess.run(orden, cwd=cwd, capture_output=True, text=True, timeout=tiempo, env=entorno)
    if p.returncode != 0:
        raise RuntimeError(f"{orden[0]} falla:\n" + (p.stderr or p.stdout)[-2000:])
    return p, round(time.time() - t0, 2)


def filas_fs(ruta: Path) -> list[str]:
    """El .fs de Gowin es texto: una fila de «0» y «1» por trama, tras unas líneas de comentario «//»."""
    return [ln.strip() for ln in ruta.read_text().splitlines() if ln.strip() and not ln.startswith("//")]


def gowin(d: Path, fuentes, top, device, family, cst, params=None, semilla=1):
    lectura = "; ".join(f"read_verilog {f}" for f in fuentes)
    if params:
        lectura += "; chparam " + " ".join(f"-set {k} {v}" for k, v in params.items()) + f" {top}"
    seg = {}
    _, seg["sintesis"] = ejecutar(["yowasp-yosys", "-q", "-p", lectura, "-p",
                                   f"synth_gowin -top {top} -json red.json; tee -q -o stat.json stat -json"], d)
    _, seg["colocacion_rutado"] = ejecutar(
        ["yowasp-nextpnr-himbaechel-gowin", "--json", "red.json", "--write", "rutado.json", "--device", device,
         "--vopt", f"family={family}", "--vopt", f"cst={cst}", "--freq", "27", "--seed", str(semilla),
         "--report", "informe.json", "--log", "pnr.log"], d)
    _, seg["empaquetado"] = ejecutar(["gowin_pack", "-d", family, "-o", "placa.fs", "rutado.json"], d)
    return seg


def placas():
    ev = {}
    umbral = sum(c * c for c in modelo.coeficientes()) // 2
    for nombre, p in PLACAS.items():
        d = SALIDA / nombre
        if d.exists():
            shutil.rmtree(d)
        d.mkdir(parents=True)
        shutil.copy(DISENO / "rtl" / "coef.hex", d)
        fuentes = [DISENO / "rtl" / "correlador.v", ARRANQUE, AQUI / "top_correlador.v"]
        if p["top"] != "top_correlador":
            fuentes.append(AQUI / f"{p['top']}.v")
        seg = gowin(d, fuentes, p["top"], p["device"], p["family"], AQUI / p["cst"], {"UMBRAL": umbral})
        inf = json.loads((d / "informe.json").read_text())
        filas = filas_fs(d / "placa.fs")
        ev[nombre] = {"device": p["device"], "family": p["family"], "umbral": umbral, "segundos": seg,
                      "uso": {k: v for k, v in inf.get("utilization", {}).items() if v.get("used")},
                      "tramas": sum(len(f) == max(map(len, filas)) for f in filas),
                      "bits_trama": max(map(len, filas)),
                      "bits_configuracion": sum(len(f) for f in filas),
                      "bytes_fs": (d / "placa.fs").stat().st_size}
        print(nombre, json.dumps({k: v for k, v in ev[nombre].items() if k != "uso"}))
    ev["fecha"] = time.time()
    (EVID / "16a-placas.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")


UNA_LUT = """module una_lut #(parameter [15:0] INIT = 16'h6996) (
    input wire a, b, c, d, output wire f);
    LUT4 #(.INIT(INIT)) l (.I0(a), .I1(b), .I2(c), .I3(d), .F(f));
endmodule
"""
CST_LUT = 'IO_LOC "a" 25;\nIO_LOC "b" 26;\nIO_LOC "c" 27;\nIO_LOC "d" 28;\nIO_LOC "f" 10;\n'


def bits():
    """Una LUT4 con INIT = 0x6996 y con cada uno de sus 16 bits invertido: qué bits del .fs cambian."""
    base = SALIDA / "lut"
    if base.exists():
        shutil.rmtree(base)
    res, ref, coloc = [], None, None
    for i in [None] + list(range(16)):
        init = 0x6996 ^ (0 if i is None else 1 << i)
        d = base / f"init_{init:04x}"
        d.mkdir(parents=True)
        (d / "una_lut.v").write_text(UNA_LUT)
        (d / "lut.cst").write_text(CST_LUT)
        gowin(d, [d / "una_lut.v"], "una_lut", "GW1NR-LV9QN88PC6/I5", "GW1N-9C", d / "lut.cst",
              {"INIT": f"16'h{init:04x}"})
        lugar = re.findall(r"(X\d+Y\d+/LUT\d)", (d / "rutado.json").read_text())
        filas = filas_fs(d / "placa.fs")
        largo = max(len(f) for f in filas)     # las primeras filas son la cabecera, más cortas
        m = np.array([[c == "1" for c in f.ljust(largo, "0")] for f in filas], dtype=np.int8)
        if ref is None:
            ref, coloc = m, sorted(set(lugar))
            dims = m.shape
            largos = [len(f) for f in filas]
            cabecera = largos.index(largo)                      # líneas antes de la primera trama
            n_tramas = sum(1 for x in largos if x == largo)
            continue
        dif = np.argwhere(m != ref)
        res.append({"bit_init": i, "init": f"{init:04x}", "colocacion": sorted(set(lugar)),
                    "distancia": int(len(dif)), "posiciones": dif.tolist()})
        print(i, len(dif), dif.tolist()[:6])
    (EVID / "16a-bits.json").write_text(json.dumps(
        {"fecha": time.time(), "dispositivo": "GW1NR-LV9QN88PC6/I5", "init_base": "6996", "colocacion_base": coloc,
         "lineas": dims[0], "lineas_cabecera": cabecera, "tramas": n_tramas, "bits_trama": dims[1],
         "cambios": res}, indent=1) + "\n", encoding="utf-8")


# ---------------------------------------------------------------- regla de Rent
RENT_DISENOS = ["16a-correlador", "07a-suma-ventana", "10a-ordenacion", "12a-carga", "43b-cordic"]
RENT_EJERCICIO = ["14a-avalon-mm"]          # la solución del ejercicio 11


def red_de(diseno: str) -> tuple[list[list[int]], set[int], int]:
    """Celdas (lista de redes de cada una), redes que salen por los puertos y nº de celdas, tras synth_gowin."""
    sys.path.insert(0, str(REPO / "herramientas"))
    import banco
    dd = REPO / "hdl" / diseno
    cfg = banco.cargar(dd)
    d = SALIDA / "rent" / diseno
    d.mkdir(parents=True, exist_ok=True)
    banco._copiar_datos(dd, d)
    lectura = "; ".join(f"read_verilog -sv {dd / f}" for f in cfg["verilog"])
    if cfg["parametros"]:
        lectura += "; chparam " + " ".join(f"-set {k} {v}" for k, v in cfg["parametros"].items()) + f" {cfg['top']}"
    ejecutar(["yowasp-yosys", "-q", "-p", lectura, "-p", f"synth_gowin -top {cfg['top']} -noiopads -json red.json"], d)
    mod = json.loads((d / "red.json").read_text())["modules"][cfg["top"]]
    reloj = set(mod["ports"].get(cfg["reloj"], {}).get("bits", []))
    puertos = {b for n, p in mod["ports"].items() for b in p["bits"] if isinstance(b, int)} - reloj
    celdas = []
    for c in mod["cells"].values():
        redes = sorted({b for bs in c["connections"].values() for b in bs if isinstance(b, int) and b not in reloj})
        if redes:
            celdas.append(redes)
    return celdas, puertos, len(celdas)


def biparte(idx: list[int], celdas: list[list[int]]) -> tuple[list[int], list[int]]:
    """Bipartición espectral: vector de Fiedler del grafo de cliques (peso 1/(d−1)), corte por la mediana."""
    from scipy.sparse import coo_matrix, diags
    from scipy.sparse.linalg import eigsh
    pos = {c: i for i, c in enumerate(idx)}
    por_red: dict[int, list[int]] = {}
    for c in idx:
        for r in celdas[c]:
            por_red.setdefault(r, []).append(pos[c])
    f, cc, w = [], [], []
    for miembros in por_red.values():
        k = len(miembros)
        if 2 <= k <= 64:
            for a in miembros:
                for b in miembros:
                    if a != b:
                        f.append(a); cc.append(b); w.append(1.0 / (k - 1))
    n = len(idx)
    A = coo_matrix((w, (f, cc)), shape=(n, n)).tocsr()
    L = diags(np.asarray(A.sum(axis=1)).ravel()) - A
    try:
        if n < 400:
            val, vec = np.linalg.eigh(L.toarray())
        else:
            val, vec = eigsh(L, k=2, sigma=-1e-3, which="LM")
        v = vec[:, 1]
    except Exception:
        v = np.arange(n, dtype=float)
    orden = np.argsort(v, kind="stable")
    return [idx[i] for i in orden[: n // 2]], [idx[i] for i in orden[n // 2:]]


def rent_de(diseno: str) -> dict:
    celdas, puertos, n = red_de(diseno)
    cuenta: dict[int, int] = {}
    for c in celdas:
        for r in c:
            cuenta[r] = cuenta.get(r, 0) + 1
    niveles: dict[int, list[tuple[int, int]]] = {}
    pila = [(list(range(n)), 0)]
    while pila:
        idx, nivel = pila.pop()
        dentro: dict[int, int] = {}
        for c in idx:
            for r in celdas[c]:
                dentro[r] = dentro.get(r, 0) + 1
        T = sum(1 for r, k in dentro.items() if k < cuenta[r] or r in puertos)
        niveles.setdefault(nivel, []).append((len(idx), T))
        if len(idx) >= 4:
            a, b = biparte(idx, celdas)
            pila += [(a, nivel + 1), (b, nivel + 1)]
    tabla = [{"nivel": k, "g": float(np.mean([g for g, _ in v])), "T": float(np.mean([t for _, t in v])),
              "particiones": len(v)} for k, v in sorted(niveles.items())]
    # ajuste en la región II: sin el diseño entero (nivel 0) ni las hojas de menos de 4 celdas
    reg = [t for t in tabla if t["nivel"] >= 1 and t["g"] >= 4]
    p, lnt = np.polyfit(np.log([t["g"] for t in reg]), np.log([t["T"] for t in reg]), 1)
    print(diseno, n, "celdas, p =", round(p, 3), "t =", round(float(np.exp(lnt)), 2))
    return {"celdas": n, "p": float(p), "t": float(np.exp(lnt)), "niveles": tabla}


def rent():
    ev = {"fecha": time.time(), "disenos": {d: rent_de(d) for d in RENT_DISENOS},
          "ejercicio": {d: rent_de(d) for d in RENT_EJERCICIO}}
    (EVID / "16a-rent.json").write_text(json.dumps(ev, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    a = sys.argv[1:]
    {"placas": placas, "bits": bits, "rent": rent}.get(a[0] if a else "", lambda: print(__doc__))()
