"""Barrido de ocupación de 12a-carga (capítulo 12): Fmax de nextpnr frente a la fracción del chip usada.

    ~/.venvs/fpga/bin/python hdl/12a-carga/ocupacion.py [ice40 ecp5]
    ~/.venvs/fpga/bin/python hdl/12a-carga/ocupacion.py global      # iCE40 con SALTO = K/2
    ~/.venvs/fpga/bin/python hdl/12a-carga/ocupacion.py paralelo ecp5   # todas las K y semillas a la vez

Para cada familia y cada K sintetiza el núcleo con el envoltorio de tres patillas del banco (las mismas opciones
que herramientas/banco.py), lo coloca y ruta con nextpnr con tres semillas, y guarda en evidencia/12a-ocupacion.json
las celdas lógicas usadas y totales que imprime nextpnr y la Fmax de cada semilla. Gowin no entra: su modelo de
tiempos en nextpnr da cifras imposibles.
"""
from __future__ import annotations

import json
import re
import sys
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[1]
sys.path.insert(0, str(REPO / "herramientas"))
import banco  # noqa: E402

EVID = REPO / "evidencia" / "12a-ocupacion.json"
KS = {"ice40": [4, 8, 16, 24, 32, 40, 48, 56, 64, 68, 72, 76, 80, 84, 88],
      "ecp5": [16, 64, 128, 192, 256, 320, 384, 448]}
# celdas lógicas que cuenta nextpnr en cada familia: la ocupación es la mayor de sus fracciones
CELDAS = {"ice40": ("ICESTORM_LC",), "ecp5": ("TRELLIS_COMB", "TRELLIS_FF")}
SEMILLAS = (1, 2, 3)


def preparar(fam: str, k: int, salto: int = 1):
    """Síntesis con el envoltorio del banco; devuelve la carpeta, la red, las opciones de nextpnr y la configuración."""
    cfg = banco.cargar(AQUI)
    cfg["parametros"] = dict(cfg["parametros"], K=k, SALTO=salto)
    orden, pnr = banco.FAMILIAS[fam]
    d = banco.CONSTRUCCION / "12a-ocupacion" / f"{fam}-{k}-{salto}"
    d.mkdir(parents=True, exist_ok=True)
    lectura = "; ".join(f"read_verilog -sv {AQUI / f}" for f in cfg["verilog"])
    lectura += "; chparam " + " ".join(f"-set {a} {v}" for a, v in cfg["parametros"].items()) + f" {cfg['top']}"
    env = d / "envoltorio.v"
    env.write_text(banco.envoltorio(cfg, banco._puertos(AQUI, cfg, d)))
    red = d / "red.json"
    banco._ejecutar(["yowasp-yosys", "-q", "-p", lectura + f"; read_verilog {env}",
                     "-p", f"{orden} -top banco_envoltorio -json {red}"], d, tiempo=3600)
    return d, red, pnr, cfg


def semilla(fam, k, d, red, pnr, cfg, s):
    """Una colocación y rutado; cada semilla en su carpeta para poder lanzarlas a la vez."""
    ds = d / f"s{s}"
    ds.mkdir(exist_ok=True)
    extra = {"ice40": ["--asc", "salida.asc"], "ecp5": ["--textcfg", "salida.config"]}[fam]
    t0 = time.time()
    try:
        p = banco._ejecutar([*pnr, "--json", str(red), "--freq", str(cfg["frecuencia_mhz"]), "--seed", str(s),
                             *extra], ds, tiempo=5400)
    except Exception as e:   # tiempo agotado
        return {"seed": s, "error": str(e)[:200], "segundos": round(time.time() - t0, 1)}
    fm = re.findall(r"Max frequency for clock\s+'[^']*':\s+([\d.]+) MHz", p.stderr)
    uso = {n: (int(a), int(b)) for n, a, b in re.findall(r"Info:\s+(\w+):\s+(\d+)/\s*(\d+)", p.stderr)}
    return {"seed": s, "fmax": float(fm[-1]) if fm else None, "segundos": round(time.time() - t0, 1),
            "uso": {n: uso[n] for n in CELDAS[fam] if n in uso}}


def paralelo(fam: str, ks: list[int], hilos: int = 15) -> list[dict]:
    """Todas las K y semillas de una familia a la vez (el nextpnr de YoWASP usa un solo hilo)."""
    from concurrent.futures import ThreadPoolExecutor, as_completed
    prep = {k: preparar(fam, k) for k in ks}
    res = {k: [] for k in ks}
    with ThreadPoolExecutor(hilos) as ex:
        fut = {ex.submit(semilla, fam, k, *prep[k], s): k for k in ks for s in SEMILLAS}
        for f in as_completed(fut):
            res[fut[f]].append(f.result())
            print(fam, fut[f], json.dumps(f.result()), flush=True)
    filas = []
    for k in ks:
        rs = sorted(res[k], key=lambda r: r["seed"])
        ok = [r for r in rs if r.get("fmax")]
        fila = {"k": k, "fmax_mhz": [r.get("fmax") for r in rs], "segundos": [r["segundos"] for r in rs]}
        if ok:
            fila["uso"] = ok[0]["uso"]
            fila["ocupacion"] = max(a / b for a, b in ok[0]["uso"].values())
        else:
            fila["error"] = [r.get("error") for r in rs]
        filas.append(fila)
    return filas


def una(fam: str, k: int, salto: int = 1) -> dict:
    cfg = banco.cargar(AQUI)
    cfg["parametros"] = dict(cfg["parametros"], K=k, SALTO=salto)
    orden, pnr = banco.FAMILIAS[fam]
    d = banco.CONSTRUCCION / "12a-ocupacion" / f"{fam}-{k}-{salto}"
    d.mkdir(parents=True, exist_ok=True)
    lectura = "; ".join(f"read_verilog -sv {AQUI / f}" for f in cfg["verilog"])
    lectura += "; chparam " + " ".join(f"-set {a} {v}" for a, v in cfg["parametros"].items()) + f" {cfg['top']}"
    env = d / "envoltorio.v"
    env.write_text(banco.envoltorio(cfg, banco._puertos(AQUI, cfg, d)))
    red = d / "red.json"
    p = banco._ejecutar(["yowasp-yosys", "-q", "-p", lectura + f"; read_verilog {env}",
                         "-p", f"{orden} -top banco_envoltorio -json {red}"], d, tiempo=3600)
    if p.returncode:
        return {"error": p.stderr[-500:]}
    extra = {"ice40": ["--asc", "salida.asc"], "ecp5": ["--textcfg", "salida.config"]}[fam]
    r = {"k": k, "fmax_mhz": [], "segundos": []}
    for s in SEMILLAS:
        t0 = time.time()
        p = banco._ejecutar([*pnr, "--json", str(red), "--freq", str(cfg["frecuencia_mhz"]), "--seed", str(s),
                             *extra], d, tiempo=3600)
        r["segundos"].append(round(time.time() - t0, 1))
        fm = re.findall(r"Max frequency for clock\s+'[^']*':\s+([\d.]+) MHz", p.stderr)
        r["fmax_mhz"].append(float(fm[-1]) if fm else None)
        uso = {n: (int(a), int(b)) for n, a, b in re.findall(r"Info:\s+(\w+):\s+(\d+)/\s*(\d+)", p.stderr)}
        r["uso"] = {n: uso[n] for n in CELDAS[fam] if n in uso}
        if r["uso"]:
            r["ocupacion"] = max(a / b for a, b in r["uso"].values())
        if p.returncode and not fm:   # nextpnr también acaba en error si no llega a --freq: vale la Fmax
            r["error"] = p.stderr.strip().splitlines()[-2:]
            break
    print(fam, json.dumps(r), flush=True)
    return r


def global_(fam="ice40"):
    """La misma carga con la vecina a media vuelta (SALTO = K/2): cables que cruzan el chip."""
    arch = REPO / "evidencia" / "12a-ocupacion-global.json"
    filas = []
    for k in KS[fam]:
        r = una(fam, k, max(1, k // 2))
        filas.append(r)
        if "error" in r:
            break
    arch.write_text(json.dumps({"fecha": time.time(), fam: filas}, indent=1) + "\n", encoding="utf-8")


def main(familias):
    ev = json.loads(EVID.read_text()) if EVID.exists() else {}
    for fam in familias:
        filas = []
        for k in KS[fam]:
            r = una(fam, k)
            filas.append(r)
            if "error" in r:   # ya no cabe
                break
        ev[fam] = filas
        ev["fecha"] = time.time()
        EVID.write_text(json.dumps(ev, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    if sys.argv[1:2] == ["global"]:
        global_()
    elif sys.argv[1:2] == ["paralelo"]:   # p. ej. «paralelo ecp5»: añade esa familia a la evidencia
        fam = sys.argv[2]
        filas = paralelo(fam, KS[fam])
        ev = json.loads(EVID.read_text()) if EVID.exists() else {}
        ev[fam], ev["fecha"] = filas, time.time()
        EVID.write_text(json.dumps(ev, indent=1) + "\n", encoding="utf-8")
    else:
        main(sys.argv[1:] or ["ice40", "ecp5"])
