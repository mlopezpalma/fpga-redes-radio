"""32c en la Tang Nano 20K hasta el bitstream, con la cadena abierta (capítulo 32).

    ~/.venvs/fpga/bin/python hdl/32c-dvi-patron/placas/construir.py [640x480] [1280x720]

yosys (synth_gowin) → nextpnr-himbaechel-gowin con tang_nano_20k.cst → gowin_pack (Apicula).
Guarda los .fs en .construccion/32c-placas/, el extracto del informe de nextpnr en
evidencia/caminos/32c-<modo>.txt y las cifras en evidencia/32c-placas.json.
La Fmax que da nextpnr para Gowin no es fiable (capítulo «El flujo de diseño»): no se guarda.
"""
import importlib.util
import json
import re
import sys
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[2]
HDL = REPO / "hdl"
spec = importlib.util.spec_from_file_location("construir06", HDL / "06a-barrido/placas/construir.py")
c06 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(c06)          # reutiliza ejecutar() y extracto() de 06a

FUENTES = [HDL / "06a-barrido/placas/arranque.v", HDL / "32a-vga-timing/rtl/vga_timing.v",
           HDL / "32b-tmds/rtl/tmds.v", AQUI.parent / "rtl/patron.v", AQUI.parent / "rtl/dvi_patron.v",
           AQUI / "top_tang_nano_20k.v"]
MODOS = {"640x480": "", "1280x720": "-D MODO_720P"}


def construye(modo):
    d = REPO / ".construccion" / "32c-placas" / modo
    d.mkdir(parents=True, exist_ok=True)
    fuentes = " ".join(str(f) for f in FUENTES)
    _, t_s = c06.ejecutar(["yowasp-yosys", "-q", "-l", "yosys.log", "-p",
                           f"read_verilog {MODOS[modo]} {fuentes}; "
                           "synth_gowin -family gw2a -top top_tang_nano_20k -json sintesis.json"], d)
    p, t_p = c06.ejecutar(["yowasp-nextpnr-himbaechel-gowin", "--json", "sintesis.json", "--write", "rutado.json",
                           "--device", "GW2AR-LV18QN88C8/I7", "--vopt", "family=GW2A-18C",
                           "--vopt", f"cst={AQUI / 'tang_nano_20k.cst'}"], d)
    _, t_k = c06.ejecutar(["gowin_pack", "-d", "GW2A-18C", "-o", "placa.fs", "rutado.json"], d)
    log = p.stderr + p.stdout
    uso = {m.group(1): int(m.group(2)) for m in
           re.finditer(r"Info:\s+(\S+):\s+(\d+)/\s*\d+\s+\d+%", log) if m.group(2) != "0"}
    caminos = REPO / "evidencia" / "caminos"
    caminos.mkdir(parents=True, exist_ok=True)
    texto = [l for l in c06.extracto(log) if "Max frequency" not in l]
    (caminos / f"32c-{modo}.txt").write_text("\n".join(texto[:texto.index("")] if "" in texto else texto)
                                             + "\n", encoding="utf-8")
    return {"segundos": {"yosys": t_s, "nextpnr": t_p, "gowin_pack": t_k}, "uso": uso,
            "bitstream": str((d / "placa.fs").relative_to(REPO)),
            "bits_configuracion": c06.bits_bitstream(d / "placa.fs")}


if __name__ == "__main__":
    modos = sys.argv[1:] or list(MODOS)
    arch = REPO / "evidencia" / "32c-placas.json"
    ev = json.loads(arch.read_text()) if arch.exists() else {}
    for m in modos:
        ev[m] = construye(m)
        print(m, json.dumps(ev[m], ensure_ascii=False))
    ev["fecha"] = time.time()
    arch.write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
