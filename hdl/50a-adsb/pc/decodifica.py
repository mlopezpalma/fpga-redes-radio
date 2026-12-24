"""Decodificación en el PC de los mensajes ADS-B que entrega 50a: identificación, altitud y posición CPR.

Las fórmulas son las de J. Sun, «The 1090 Megahertz Riddle», 2.ª ed., TU Delft OPEN Publishing, 2021
(CC BY-NC-SA 4.0), caps. «ADS-B basics», «Aircraft identification» y «Airborne position».

Uso:  python decodifica.py fichero.txt      (líneas «*8D4840D6202CC371C32CE0576098;», formato AVR de dump1090)
      python decodifica.py --grabacion      (pasa modes1.bin por el modelo bit a bit de 50a y decodifica)
"""
import math
import sys
from pathlib import Path

NZ = 15
CARACTERES = "#ABCDEFGHIJKLMNOPQRSTUVWXYZ##### ###############0123456789######"


def campos(h):
    """DF, CA, dirección ICAO, TC y ME de un mensaje en hexadecimal."""
    v = int(h, 16)
    n = len(h) * 4
    df = v >> (n - 5)
    if n == 56:
        return {"df": df, "icao": f"{(v >> 24) & 0xFFFFFF:06X}"}
    me = (v >> 24) & ((1 << 56) - 1)
    return {"df": df, "ca": (v >> 104) & 7, "icao": f"{(v >> 80) & 0xFFFFFF:06X}", "tc": me >> 51, "me": me}


def indicativo(me):
    """TC 1–4: ocho caracteres de 6 bits."""
    return "".join(CARACTERES[(me >> (42 - 6 * k)) & 63] for k in range(8)).replace("#", "").strip()


def altitud(me):
    """TC 9–18: 12 bits de altitud; con Q = 1, N·25 − 1000 pies (el bit Q, el octavo, se quita)."""
    alt = (me >> 36) & 0xFFF
    if not (alt >> 4) & 1:
        return None                      # código de Gillham, no se decodifica aquí
    n = ((alt >> 5) << 4) | (alt & 0xF)
    return 25 * n - 1000


def cpr(me):
    """(F, lat_cpr, lon_cpr): bit de trama impar y las dos fracciones de 17 bits."""
    return (me >> 34) & 1, ((me >> 17) & 0x1FFFF) / 2**17, (me & 0x1FFFF) / 2**17


def nl(lat):
    """Número de zonas de longitud a la latitud lat (grados)."""
    if abs(lat) >= 87:
        return 1 if abs(lat) > 87 else 2
    a = 1 - (1 - math.cos(math.pi / (2 * NZ))) / math.cos(math.pi / 180 * lat) ** 2
    return math.floor(2 * math.pi / math.acos(a))


def posicion_global(par, impar, ultima_par):
    """Decodificación global: una trama par y otra impar, recibidas seguidas."""
    _, lat_e, lon_e = par
    _, lat_o, lon_o = impar
    j = math.floor(59 * lat_e - 60 * lat_o + 0.5)
    la_e = 360 / 60 * (j % 60 + lat_e)
    la_o = 360 / 59 * (j % 59 + lat_o)
    la_e -= 360 if la_e >= 270 else 0
    la_o -= 360 if la_o >= 270 else 0
    if nl(la_e) != nl(la_o):
        return None              # zonas distintas: hay que esperar otra pareja
    lat = la_e if ultima_par else la_o
    n = nl(lat)
    m = math.floor(lon_e * (n - 1) - lon_o * n + 0.5)
    ni = max(n, 1) if ultima_par else max(n - 1, 1)
    lon = 360 / ni * (m % ni + (lon_e if ultima_par else lon_o))
    return lat, lon - 360 if lon >= 180 else lon


def posicion_local(trama, ref):
    """Decodificación local con una posición de referencia a menos de 180 NM."""
    f, lat_c, lon_c = trama
    dlat = 360 / (4 * NZ - f)
    j = math.floor(ref[0] / dlat) + math.floor((ref[0] % dlat) / dlat - lat_c + 0.5)
    lat = dlat * (j + lat_c)
    dlon = 360 / max(nl(lat) - f, 1)
    m = math.floor(ref[1] / dlon) + math.floor((ref[1] % dlon) / dlon - lon_c + 0.5)
    return lat, dlon * (m + lon_c)


def decodifica(mensajes):
    """mensajes: lista de hexadecimales con síndrome cero. Devuelve una lista de diccionarios, uno por mensaje,
    y la tabla de aviones {icao: {indicativo, altitud, posiciones}}."""
    aviones, filas = {}, []
    for h in mensajes:
        c = campos(h)
        av = aviones.setdefault(c["icao"], {"indicativo": None, "altitud": None, "pos": [], "cpr": [None, None]})
        fila = {"hex": h, **{k: v for k, v in c.items() if k != "me"}}
        if c["df"] in (17, 18) and 1 <= c["tc"] <= 4:
            av["indicativo"] = fila["indicativo"] = indicativo(c["me"])
        elif c["df"] in (17, 18) and 9 <= c["tc"] <= 18:
            av["altitud"] = fila["altitud"] = altitud(c["me"])
            t = cpr(c["me"])
            av["cpr"][t[0]] = t
            p = None
            if av["pos"]:
                p = posicion_local(t, av["pos"][-1])
            elif None not in av["cpr"]:
                p = posicion_global(av["cpr"][0], av["cpr"][1], ultima_par=(t[0] == 0))
            if p:
                av["pos"].append(p)
                fila["posicion"] = p
        filas.append(fila)
    return filas, aviones


def de_grabacion():
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
    import modelo
    i, q = modelo.lee_grabacion()
    r = modelo.recibe_vec(i, q)
    return [f"{msg >> (0 if lg else 56):0{28 if lg else 14}X}" for _, msg, lg, s in r if s == 0]


if __name__ == "__main__":
    ej = posicion_global(cpr(campos("8D40621D58C382D690C8AC2863A7")["me"]),
                         cpr(campos("8D40621D58C386435CC412692AD6")["me"]), ultima_par=True)
    assert abs(ej[0] - 52.2572021484375) < 1e-9 and abs(ej[1] - 3.91937255859375) < 1e-9, ej
    assert indicativo(campos("8D4840D6202CC371C32CE0576098")["me"]) == "KLM1023"
    assert altitud(campos("8D40621D58C382D690C8AC2863A7")["me"]) == 38000
    if len(sys.argv) > 1 and sys.argv[1] == "--grabacion":
        msgs = de_grabacion()
    elif len(sys.argv) > 1:
        msgs = [l.strip().strip("*;") for l in Path(sys.argv[1]).read_text().splitlines() if l.startswith("*")]
    else:
        msgs = []
    filas, aviones = decodifica(msgs)
    for f in filas:
        extra = f.get("indicativo") or (f"{f['altitud']} ft" if f.get("altitud") is not None else "")
        pos = f"  {f['posicion'][0]:.5f} {f['posicion'][1]:.5f}" if "posicion" in f else ""
        print(f"{f['hex']:28s} DF{f['df']:<2d} {f['icao']} {extra}{pos}")
    for icao, a in aviones.items():
        print(icao, a["indicativo"], a["altitud"], len(a["pos"]), "posiciones")
