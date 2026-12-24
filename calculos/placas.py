"""Precios de las placas, desde investigacion/placas.json (fecha de consulta incluida): {=placas.clave}.

Clave = nombre de la placa en minúsculas, sin acentos, con «_» (p. ej. «sipeed_tang_nano_20k»), más los alias de
ALIAS. Las placas sin precio verificado dan «precio a verificar», nunca una cifra inventada.
"""
import json
import re
import sys
import unicodedata
from pathlib import Path

PLACAS = Path(__file__).resolve().parents[2] / "investigacion" / "placas.json"
ALIAS = {"kv260": "Kria KV260", "kr260": "Kria KR260", "kd240": "Kria KD240", "pynq_z2": "PYNQ-Z2",
         "ebaz4205": "EBAZ4205", "tang_nano_9k": "Tang Nano 9K", "tang_nano_20k": "Tang Nano 20K",
         "tang_primer_25k": "Tang Primer 25K", "tang_mega_138k": "Tang Mega 138K", "colorlight_i5": "Colorlight i5",
         "colorlight_5a75b": "Colorlight 5A-75B", "icesugar_nano": "iCESugar-nano", "icebreaker": "iCEBreaker",
         "icestick": "iCEstick", "ulx3s": "ULX3S", "orangecrab": "OrangeCrab", "de10_nano": "DE10-Nano",
         "de10_lite": "DE10-Lite", "cyclone_iv": "EP4CE6", "agilex3": "AXC3000", "xyloni": "Xyloni",
         "ti60": "Ti60", "polarfire_disco": "Discovery Kit", "icicle": "Icicle", "gatemate": "GateMate A1",
         "pluto": "ADALM-PLUTO", "pluto_plus": "Pluto+", "libresdr": "LibreSDR", "bladerf": "bladeRF",
         "an108": "AN108", "arty_a7": "Arty A7-100T", "basys3": "Basys 3", "zuboard": "ZUBoard"}
MESES = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre",
         "noviembre", "diciembre"]


def clave(nombre: str) -> str:
    t = unicodedata.normalize("NFD", nombre.lower())
    t = "".join(c for c in t if unicodedata.category(c) != "Mn")
    return re.sub(r"[^a-z0-9]+", "_", t).strip("_")


def texto(p: dict) -> str:
    if p.get("precio") is None:
        return "precio a verificar"
    v = p["precio"]
    cifra = f"{v:.0f}" if abs(v - round(v)) < 0.01 or v >= 100 else f"{v:.2f}".replace(".", ",")
    a, m, _ = p["fecha_consulta"].split("-")
    mon = {"USD": "USD", "EUR": "€"}.get(p["moneda"], p["moneda"])
    return f"≈ {cifra} {mon} ({MESES[int(m) - 1]} de {a})"


def main() -> None:
    placas = json.loads(PLACAS.read_text(encoding="utf-8"))
    r = {clave(p["placa"]): texto(p) for p in placas}
    for a, busca in ALIAS.items():
        hits = [p for p in placas if busca.lower() in p["placa"].lower()]
        if len(hits) != 1:
            raise SystemExit(f"alias {a}: {len(hits)} placas contienen «{busca}»")
        r[a] = texto(hits[0])
    json.dump(r, sys.stdout, ensure_ascii=False)


if __name__ == "__main__":
    main()
