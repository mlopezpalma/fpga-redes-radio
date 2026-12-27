"""Cifras de los sistemas de varias IP (sistemas/SN, herramientas/sistema.py): {=sistemas.clave}.

Salen de evidencia/SN-sistema.json (Vivado: validación, direcciones, recursos tras el rutado, holgura y tiempos),
evidencia/SN-sistema-banco.json (el banco de la cadena) y evidencia/SN-sistema-bd.json (el diseño de bloques que
exporta Vivado). Claves, con n = 1…6 (S1 visión, S2 audio, S3 radio QPSK, S4 enlace 8b/10b, S5 UART y CRC, S6 limpiar
la imagen y medir):
  sn_lut, sn_ff, sn_bram, sn_dsp        recursos de todo el diseño (con el PS y los bloques de AMD) tras el rutado
  sn_lut_ip, sn_ff_ip, sn_bram_ip, sn_dsp_ip   los de las IP del libro y sus adaptadores (report_utilization -hier)
  sn_lut_pct                            LUT de todo el diseño sobre las del xck26
  sn_wns, sn_whs                        holgura del peor camino de preparación y de mantenimiento (ns)
  sn_min                                minutos de Vivado (diseño de bloques + síntesis, implementación y bitstream)
  sn_celdas                             celdas del diseño de bloques (las que dibuja la figura)
  sn_base_<celda>, sn_rango_<celda>     dirección y tamaño de cada esclavo en el mapa de M_AXI_HPM0_FPD
  sn_muestras, sn_ciclos, sn_banco      palabras comparadas a la salida, ciclos de aclk y «pasa» o «no pasa»
  sn_entradas                           palabras que el banco mete por la entrada de la cadena
y las propias de cada sistema (s4_desfase, s5_crc, s6_n0 …), comentadas abajo.
Uso: python calculos/sistemas.py → JSON {clave: texto ya formateado, con coma decimal}.
"""
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"
CLAVES = {1: "S1", 2: "S2", 3: "S3", 4: "S4", 5: "S5", 6: "S6"}
NO_IP = {"ps", "smc", "smc_hp", "rst_pl", "rst_pclk", "dma", "irq"}   # bloques de AMD que no son de la cadena


def coma(v, dec=2):
    if isinstance(v, int):
        s = f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def ev(nombre):
    p = EVID / f"{nombre}.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else None


def hexa(v: str) -> str:
    x = int(v, 16)
    return f"0x{x >> 16:04X}_{x & 0xFFFF:04X}"


def tam(v: str) -> str:
    x = int(v, 16)
    return f"{x // 1024} KiB" if x < 1 << 20 else f"{x >> 20} MiB"


def cifras() -> dict:
    r = {}
    for n, c in CLAVES.items():
        p = f"s{n}_"
        v, b, bd = ev(f"{c}-sistema"), ev(f"{c}-sistema-banco"), ev(f"{c}-sistema-bd")
        if v:
            for k in ("lut", "ff", "bram", "dsp"):
                if v.get(k):
                    u = v[k]["usado"]
                    r[p + k] = coma(int(u)) if float(u).is_integer() else coma(u, 1)
            if v.get("lut"):
                r[p + "lut_pct"] = coma(100 * v["lut"]["usado"] / v["lut"]["disponible"], 1) + " %"
            blo = {k: x for k, x in (v.get("bloques") or {}).items() if k not in NO_IP and not k.startswith("rst_")}
            for k in ("lut", "ff", "dsp"):
                r[p + k + "_ip"] = coma(sum(x[k] for x in blo.values()))
            br = sum(x["bram"] for x in blo.values())
            r[p + "bram_ip"] = coma(int(br)) if float(br).is_integer() else coma(br, 1)
            for k in ("wns", "whs"):
                if v.get(k + "_ns") is not None:
                    r[p + k] = coma(v[k + "_ns"], 3) + " ns"
            seg = (v.get("s_bd") or 0) + (v.get("s_impl") or 0)
            r[p + "min"] = coma(seg / 60, 0 if seg >= 600 else 1) + " min"
            for d in v.get("direcciones") or []:
                cel = d["segmento"].removeprefix("SEG_").rsplit("_", 1)[0]
                r[p + "base_" + cel] = hexa(d["desplazamiento"])
                r[p + "rango_" + cel] = tam(d["rango"])
            r[p + "validado"] = "valida" if v.get("validado") else "no valida"
        if bd:
            r[p + "celdas"] = coma(len(bd["celdas"]))
        if b:
            fl = list((b.get("flujos") or {}).values())
            r[p + "muestras"] = coma(sum(x["iguales"] for x in fl)) if fl else "0"
            r[p + "ciclos"] = coma(int(b.get("ciclos", 0)))
            r[p + "banco"] = "pasa" if b.get("pasa") else "no pasa"
            r[p + "entradas"] = coma(sum((b.get("entradas") or {}).values()))
            r[p + "conduits"] = coma(sum((b.get("conduits") or {}).values()))
            r[p + "p_listo"] = coma(b.get("p_listo", 0), 1)
            r[p + "p_valido"] = coma(b.get("p_valido", 0), 1)
            for k, x in (b.get("registros") or {}).items():
                r[p + "reg_" + k.replace(".", "_").lower()] = coma(int(x["leido"]))
    # S4: desfase que fija el alineador; S5: el CRC que deja el mensaje con su CRC (el residuo del CRC-32)
    b4 = ev("S4-sistema-banco")
    if b4 and "ali.ESTADO.DESFASE" in (b4.get("registros") or {}):
        r["s4_desfase"] = coma(b4["registros"]["ali.ESTADO.DESFASE"]["leido"])
    b5 = ev("S5-sistema-banco")
    if b5 and "crc.CRC" in (b5.get("registros") or {}):
        x = b5["registros"]["crc.CRC"]["leido"]
        r["s5_crc"] = f"0x{x >> 16:04X}_{x & 0xFFFF:04X}"
    r.update(s6())
    return r


def s6() -> dict:
    """S6: lo que mide 33d en cada imagen, del modelo de la cadena (el banco comprueba que el RTL da lo mismo, bit a
    bit): N de la primera (tabla identidad) y de la segunda (ecualizada), N sin la apertura, y la distancia del
    centroide al centro del disco desplazado tres píxeles (una ventana de 3 × 3 en 33e y en cada 33f)."""
    import importlib.util
    import math
    b = ev("S6-sistema-banco")
    if not b or not b.get("pasa"):
        return {}
    spec = importlib.util.spec_from_file_location("modelo_s6", REPO / "sistemas" / "S6-limpiar" / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    r = {}
    n0 = m.momentos(0)[0]
    n1, sx, sy = m.momentos(1)[:3]
    cx, cy, rad, _ = m.ESCENAS[1]
    r["s6_n0"] = coma(n0)
    r["s6_n1"] = coma(n1)
    r["s6_n1_sin"] = coma(m.momentos(1, "umbral")[0])
    r["s6_err"] = coma(math.hypot(sx / n1 - (cx + 3), sy / n1 - (cy + 3)), 2) + " píxeles"
    r["s6_area_disco"] = coma(round(math.pi * rad * rad))
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
