"""Medidas del capítulo 15 (Lattice y la cadena abierta) con las herramientas abiertas de verdad.

    ~/.venvs/fpga/bin/python hdl/15a-histograma/placas/medir.py [fuzz]   (desde repo/, tras banco.py hdl/15a-histograma)

1. Bitstreams de 15a-histograma, 06a-barrido y 43a-nco: icepack (iCE40) y ecppack, con y sin --compress (ECP5),
   a partir de lo que dejó el banco en .construccion/; lee las órdenes del .bin de la iCE40 (formato de IceStorm),
   cuenta los bits de cada banco de la CRAM y de la BRAM, y la fracción de unos.
2. El mapa de mosaicos de la iCE40 UP5K, del .asc de 15a: tipo, posición y bits a uno de cada mosaico.
3. Las pasadas de synth_ice40 sobre 15a: celdas tras cada etiqueta del guion.
4. Un «fuzzer» de juguete: K diseños con ocho LUT de INIT aleatorio fijadas en el mosaico (10, 10); qué bits del
   mosaico siguen a cada bit de INIT.
5. 15a con B = 12 y W = 16 en la iCE40 con y sin -spram.
6. 15a sin el atributo no_rw_check: lo que añade yosys para emular la lectura del valor anterior.
7. El camino crítico de 15a en iCE40 y ECP5: nextpnr otra vez sobre la red del banco (mismas opciones), con
   el registro, para guardar el extracto en evidencia/caminos/15a-*.txt.
Escribe evidencia/15-medidas.json.
"""
from __future__ import annotations

import json
import os
import random
import re
import shutil
import subprocess
import sys
from pathlib import Path

AQUI = Path(__file__).resolve().parent
DISENO = AQUI.parent
REPO = DISENO.parents[1]
BIN = Path(sys.executable).parent
CONS = REPO / ".construccion"
TRABAJO = CONS / "15-medidas"
SALIDA = REPO / "evidencia" / "15-medidas.json"


def ejecutar(orden, cwd):
    entorno = dict(os.environ, PATH=f"{BIN}:{os.environ.get('PATH', '')}")
    p = subprocess.run(orden, cwd=cwd, capture_output=True, text=True, timeout=1800, env=entorno)
    if p.returncode != 0:
        raise RuntimeError(f"{orden[0]} falla:\n" + (p.stderr or p.stdout)[-1500:])
    return p


# ---------------------------------------------------------------- 1. bitstream de la iCE40
def ordenes_ice40(datos: bytes) -> dict:
    """Recorre las órdenes del bitstream (IceStorm, «Bitstream File Format»): nibble alto = orden,
    nibble bajo = bytes de argumento. Devuelve los bancos de CRAM y BRAM con su anchura y altura."""
    i = datos.index(b"\x7e\xaa\x99\x7e") + 4
    banco = ancho = alto = desp = 0
    cram, bram, ordenes = [], [], 0
    unos_cram = unos_bram = 0
    while i < len(datos):
        op, n = datos[i] >> 4, datos[i] & 15
        arg = int.from_bytes(datos[i + 1:i + 1 + n], "big")
        i += 1 + n
        ordenes += 1
        if op == 1:
            banco = arg
        elif op == 6:
            ancho = arg + 1
        elif op == 7:
            alto = arg
        elif op == 8:
            desp = arg
        elif op == 0 and arg in (1, 3):
            nbytes = ancho * alto // 8
            bloque = datos[i:i + nbytes]
            unos = sum(bin(b).count("1") for b in bloque)
            (cram if arg == 1 else bram).append({"banco": banco, "ancho": ancho, "alto": alto, "desp": desp})
            if arg == 1:
                unos_cram += unos
            else:
                unos_bram += unos
            i += nbytes + 2      # los datos y dos bytes a cero
        elif op == 0 and arg == 6:
            break
    bits_cram = sum(b["ancho"] * b["alto"] for b in cram)
    bits_bram = sum(b["ancho"] * b["alto"] for b in bram)
    return {"bytes": len(datos), "bits": 8 * len(datos), "ordenes": ordenes, "cram": cram, "bram": bram,
            "bits_cram": bits_cram, "bits_bram": bits_bram, "unos_cram": unos_cram, "unos_bram": unos_bram}


def unos_archivo(ruta: Path) -> tuple[int, int]:
    d = ruta.read_bytes()
    return 8 * len(d), sum(bin(b).count("1") for b in d)


def mosaicos(asc: Path) -> dict:
    """Mosaicos del .asc: tipo, x, y, anchura en bits y bits a uno."""
    lista, actual = [], None
    for ln in asc.read_text().splitlines():
        if ln.startswith("."):
            actual = None
            m = re.match(r"\.(\w+)_tile (\d+) (\d+)", ln)
            if m:
                actual = {"tipo": m.group(1), "x": int(m.group(2)), "y": int(m.group(3)), "ancho": 0, "filas": 0,
                          "unos": 0}
                lista.append(actual)
        elif actual is not None and ln and set(ln) <= {"0", "1"}:
            actual["ancho"] = len(ln)
            actual["filas"] += 1
            actual["unos"] += ln.count("1")
    return lista


def bitstreams() -> dict:
    out = {}
    fuentes = {"15a-histograma": CONS / "15a-histograma", "06a-barrido": CONS / "06a-barrido",
               "43a-nco": CONS / "43a-nco"}
    for nombre, d in fuentes.items():
        w = TRABAJO / nombre
        w.mkdir(parents=True, exist_ok=True)
        r = {}
        asc = d / "ice40" / "salida.asc"
        if asc.exists():
            ejecutar(["yowasp-icepack", str(asc), "ice40.bin"], w)
            r["ice40"] = ordenes_ice40((w / "ice40.bin").read_bytes())
            r["ice40"]["bits_archivo"], r["ice40"]["unos_archivo"] = unos_archivo(w / "ice40.bin")
        cfg = d / "ecp5" / "salida.config"
        if cfg.exists():
            ejecutar(["yowasp-ecppack", "--input", str(cfg), "--bit", "ecp5.bit"], w)
            ejecutar(["yowasp-ecppack", "--compress", "--input", str(cfg), "--bit", "ecp5c.bit"], w)
            bits, unos = unos_archivo(w / "ecp5.bit")
            r["ecp5"] = {"bits": bits, "unos": unos, "bits_comprimido": 8 * (w / "ecp5c.bit").stat().st_size}
            # el texto de Trellis: cuántas órdenes y mosaicos con configuración
            txt = cfg.read_text()
            r["ecp5"]["mosaicos_configurados"] = len(re.findall(r"^\.tile ", txt, re.M))
            r["ecp5"]["arcos"] = len(re.findall(r"^arc: ", txt, re.M))
            r["ecp5"]["palabras_enum"] = len(re.findall(r"^enum: ", txt, re.M))
            r["ecp5"]["palabras_word"] = len(re.findall(r"^word: ", txt, re.M))
        out[nombre] = r
    return out


# ---------------------------------------------------------------- 3. pasadas de synth_ice40
ETIQUETAS = ["begin", "flatten", "coarse", "map_ram", "map_ffram", "map_gates", "map_ffs", "map_luts",
             "map_cells", "check"]


def pasadas() -> list:
    w = TRABAJO / "pasadas"
    w.mkdir(parents=True, exist_ok=True)
    guion = [f"read_verilog {DISENO / 'rtl' / 'histograma.v'}"]
    for a, b in zip(ETIQUETAS, ETIQUETAS[1:] + [""]):
        rango = f"{a}:{b}" if b else f"{a}:blif"
        guion.append(f"synth_ice40 -dsp -top histograma -run {rango}")
        guion.append(f"tee -q -o stat_{a}.json stat -json")
    ejecutar(["yowasp-yosys", "-q", "-p", "; ".join(guion)], w)
    res = []
    for a in ETIQUETAS:
        s = json.loads((w / f"stat_{a}.json").read_text())
        mod = s["modules"].get("\\histograma") or next(iter(s["modules"].values()))
        res.append({"etapa": a, "celdas": mod.get("num_cells", 0),
                    "por_tipo": mod.get("num_cells_by_type", {})})
    return res


# ---------------------------------------------------------------- 4. fuzzer de juguete
PATILLAS = {"a": 2, "b": 3, "c": 4, "d": 6, **{f"y{k}": p for k, p in enumerate([9, 10, 11, 12, 13, 18, 19, 20])}}


def fuzz(K=20, semilla=15) -> dict:
    w = TRABAJO / "fuzz"
    if w.exists():
        shutil.rmtree(w)
    w.mkdir(parents=True)
    (w / "f.pcf").write_text("".join(f"set_io {s} {p}\n" for s, p in PATILLAS.items()))
    rng = random.Random(semilla)
    inits, mosaico = [], []

    def depende_de_todas(v):
        for e in range(4):
            m = 1 << e
            if all(((v >> i) & 1) == ((v >> (i ^ m)) & 1) for i in range(16)):
                return False
        return True
    for k in range(K):
        fila = []
        while len(fila) < 8:
            v = rng.randrange(1 << 16)
            if depende_de_todas(v):
                fila.append(v)
        inits.append(fila)
        luts = "\n".join(
            f'  (* BEL="X10/Y10/lc{j}" *) SB_LUT4 #(.LUT_INIT(16\'h{v:04X})) l{j} '
            f"(.I0(a), .I1(b), .I2(c), .I3(d), .O(y{j}));" for j, v in enumerate(fila))
        (w / "f.v").write_text("module f(input a, b, c, d, output y0, y1, y2, y3, y4, y5, y6, y7);\n"
                               + luts + "\nendmodule\n")
        ejecutar(["yowasp-yosys", "-q", "-p", "read_verilog f.v; synth_ice40 -top f -json f.json"], w)
        ejecutar(["yowasp-nextpnr-ice40", "-q", "--up5k", "--package", "sg48", "--pcf", "f.pcf", "--json", "f.json",
                  "--asc", "f.asc", "--seed", "1"], w)
        txt = (w / "f.asc").read_text()
        m = re.search(r"^\.logic_tile 10 10\n((?:[01]+\n){16})", txt, re.M)
        mosaico.append("".join(m.group(1).split()))
    N = len(mosaico[0])
    bits = [[int(mosaico[k][i]) for k in range(K)] for i in range(N)]
    # para cada bit de INIT, los bits del mosaico que lo han seguido en los k primeros diseños
    candidatos = []        # [k-1] -> lista de 128 cuentas
    hallados = {}
    for kk in range(1, K + 1):
        fila = []
        for j in range(8):
            for b in range(16):
                patron = [(inits[k][j] >> b) & 1 for k in range(kk)]
                c = [i for i in range(N) if bits[i][:kk] == patron]
                fila.append(len(c))
                if kk == K and len(c) == 1:
                    hallados[f"lc{j}.INIT[{b}]"] = [c[0] // 54, c[0] % 54]
        candidatos.append(fila)
    varian = sum(1 for i in range(N) if 0 < sum(bits[i]) < K)
    return {"K": K, "N": N, "bits_que_varian": varian, "candidatos": candidatos, "hallados": hallados,
            "semilla": semilla, "inits": inits, "mosaicos": mosaico}


# ---------------------------------------------------------------- 5. SPRAM
def spram() -> dict:
    w = TRABAJO / "spram"
    w.mkdir(parents=True, exist_ok=True)
    r = {}
    for op in ("", " -spram"):
        ejecutar(["yowasp-yosys", "-q", "-p",
                  f"read_verilog {DISENO / 'rtl' / 'histograma.v'}; chparam -set B 12 -set W 16 histograma; "
                  f"synth_ice40 -dsp{op} -top histograma; tee -q -o s.json stat -json"], w)
        s = json.loads((w / "s.json").read_text())
        mod = next(iter(s["modules"].values()))
        r["spram" if op else "normal"] = mod.get("num_cells_by_type", {})
    return r


# ---------------------------------------------------------------- 6. sin no_rw_check
def rw_check() -> dict:
    w = TRABAJO / "rw"
    w.mkdir(parents=True, exist_ok=True)
    texto = (DISENO / "rtl" / "histograma.v").read_text()
    (w / "con.v").write_text(texto)
    (w / "sin.v").write_text(texto.replace("(* no_rw_check *)", ""))
    r = {}
    for fam, orden in (("ice40", "synth_ice40 -dsp"), ("ecp5", "synth_ecp5"), ("gowin", "synth_gowin")):
        for v in ("con", "sin"):
            ejecutar(["yowasp-yosys", "-q", "-p", f"read_verilog {v}.v; {orden} -top histograma; "
                      "tee -q -o s.json stat -json"], w)
            s = json.loads((w / "s.json").read_text())
            r[f"{fam}_{v}"] = next(iter(s["modules"].values())).get("num_cells_by_type", {})
    return r


# ---------------------------------------------------------------- 7. camino crítico
def caminos() -> dict:
    sys.path.insert(0, str(REPO / "hdl" / "06a-barrido" / "placas"))
    import construir     # extracto() del capítulo 6
    sys.path.insert(0, str(REPO / "herramientas"))
    import banco
    r = {}
    for fam in ("ice40", "ecp5"):
        w = TRABAJO / f"camino-{fam}"
        w.mkdir(parents=True, exist_ok=True)
        red = CONS / "15a-histograma" / fam / "red.json"
        ejecutar([*banco.FAMILIAS[fam][1], "--json", str(red), "--freq", "100", "--seed", "1", "--timing-allow-fail", "--log", "pnr.log"], w)
        log = (w / "pnr.log").read_text()
        ext = construir.extracto(log)
        (REPO / "evidencia" / "caminos" / f"15a-{fam}.txt").write_text(
            f"# nextpnr 0.11 (YoWASP), 15a-histograma con el envoltorio del banco, --freq 100 --seed 1\n"
            + "\n".join(ext) + "\n", encoding="utf-8")
        pasos = re.findall(r"Info:\s+(clk-to-q|routing|logic|setup)\s+([\d.]+)",
                           "\n".join(construir.seccion_reloj(log)))
        r[fam] = [(t, float(x)) for t, x in pasos]
    return r


if __name__ == "__main__":
    TRABAJO.mkdir(parents=True, exist_ok=True)
    if sys.argv[1:] == ["fuzz"]:          # solo el fuzzer, sobre el JSON que ya existe
        res = json.loads(SALIDA.read_text())
        res["fuzz"] = fuzz()
        SALIDA.write_text(json.dumps(res, ensure_ascii=False) + "\n", encoding="utf-8")
        sys.exit(0)
    res = {"bitstreams": bitstreams()}
    res["mosaicos_15a"] = mosaicos(CONS / "15a-histograma" / "ice40" / "salida.asc")
    res["pasadas"] = pasadas()
    res["spram"] = spram()
    res["rw_check"] = rw_check()
    res["caminos"] = caminos()
    res["fuzz"] = fuzz()
    SALIDA.write_text(json.dumps(res, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps({k: v for k, v in res.items() if k not in ("mosaicos_15a", "fuzz")}, indent=1)[:4000])
    f = res["fuzz"]
    print("fuzz N", f["N"], "varian", f["bits_que_varian"], "hallados", len(f["hallados"]))
    print([round(sum(c) / len(c), 2) for c in f["candidatos"]])
