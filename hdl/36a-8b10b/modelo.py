"""Modelo del código 8b/10b de Widmer y Franaszek (1983), bit a bit igual que rtl/c8b10b.v y rtl/c8b10b.vhd.

Formato de un símbolo de 10 bits: s[9..0] = a b c d e i f g h j; a sale primero por la línea.
Byte de entrada: H G F E D C B A con A en el bit 0; x = EDCBA (5b/6b), y = HGF (3b/4b): D.x.y o K.x.y.
Disparidad acumulada (RD): 0 = negativa (RD−), 1 = positiva (RD+). Tras el reset, RD−.

Uso: python modelo.py  → escribe rtl/dec_tabla.hex y rtl/dec_tabla_pkg.vhd (tabla del decodificador).
"""
from pathlib import Path

LAT_COD = 1   # ciclos del codificador
LAT_DEC = 1   # ciclos del decodificador

# 5b/6b: columna RD− (abcdei) de la tabla de la norma, D.00 … D.31
T6 = [0b100111, 0b011101, 0b101101, 0b110001, 0b110101, 0b101001, 0b011001, 0b111000,
      0b111001, 0b100101, 0b010101, 0b110100, 0b001101, 0b101100, 0b011100, 0b010111,
      0b011011, 0b100011, 0b010011, 0b110010, 0b001011, 0b101010, 0b011010, 0b111010,
      0b110011, 0b100110, 0b010110, 0b110110, 0b001110, 0b101110, 0b011110, 0b101011]
K28_6 = 0b001111
# 3b/4b: columna RD− (fghj); D.x.P7 en la posición 7
T4_D = [0b1011, 0b1001, 0b0101, 0b1100, 0b1101, 0b1010, 0b0110, 0b1110]
A7 = 0b0111
T4_K = [0b1011, 0b0110, 0b1010, 0b1100, 0b1101, 0b0101, 0b1001, 0b0111]   # K.28.y
K_X7 = (23, 27, 29, 30)                       # K.x.7 válidos además de K.28.y


def unos(v):
    return bin(v).count("1")


def k_valido(byte):
    x, y = byte & 31, byte >> 5
    return x == 28 or (y == 7 and x in K_X7)


def codifica(byte, k, rd):
    """Devuelve (símbolo de 10 bits, RD tras el símbolo). Un K no válido se codifica como dato."""
    x, y = byte & 31, byte >> 5
    k = bool(k) and k_valido(byte)
    c6 = K28_6 if (k and x == 28) else T6[x]
    desequ6 = unos(c6) != 3
    if rd and (desequ6 or x == 7):        # en RD+ se complementa el desequilibrado (y D.07)
        c6 ^= 0x3F
    rd6 = rd ^ desequ6
    if k and x == 28:
        c4 = T4_K[y]
        if rd6:
            c4 ^= 0xF                       # en K.28.y se complementan todos
    else:
        alt = y == 7 and (k or (rd6 == 0 and x in (17, 18, 20)) or (rd6 == 1 and x in (11, 13, 14)))
        c4 = A7 if alt else T4_D[y]
        if rd6 and (unos(c4) != 2 or y == 3):
            c4 ^= 0xF
    rd4 = rd6 ^ (unos(c4) != 2)
    return (c6 << 4) | c4, rd4


def codifica_flujo(palabras, rd=0):
    """palabras: lista de (byte, k). Devuelve la lista de (símbolo, RD tras él)."""
    r = []
    for b, k in palabras:
        s, rd = codifica(b, k, rd)
        r.append((s, rd))
    return r


def tabla_simbolos():
    """{símbolo: (byte, k, válido_en_RD−, válido_en_RD+)} con todos los símbolos válidos."""
    t = {}
    for k in (0, 1):
        for b in range(256):
            if k and not k_valido(b):
                continue
            for rd in (0, 1):
                s, _ = codifica(b, k, rd)
                e = t.get(s, [b, k, 0, 0])
                assert e[0] == b and e[1] == k, "un símbolo con dos significados"
                e[2 + rd] = 1
                t[s] = e
    return t


TABLA = tabla_simbolos()


def palabra_rom(s):
    """11 bits {válido_RD−, válido_RD+, k, byte} para el símbolo s (cero si no es un símbolo)."""
    if s not in TABLA:
        return 0
    b, k, vn, vp = TABLA[s]
    return (vn << 10) | (vp << 9) | (k << 8) | b


def decodifica(s, rd):
    """(byte, k, err_cod, err_disp, RD nueva). La RD sigue al signo de la disparidad del símbolo."""
    w = palabra_rom(s)
    vn, vp = (w >> 10) & 1, (w >> 9) & 1
    err_cod = int(not (vn or vp))
    err_disp = int(bool(vn or vp) and not (vp if rd else vn))
    d = 2 * unos(s) - 10
    rd_n = 1 if d > 0 else (0 if d < 0 else rd)
    return w & 0xFF, (w >> 8) & 1, err_cod, err_disp, rd_n


def decodifica_flujo(simbolos, rd=0):
    r = []
    for s in simbolos:
        b, k, ec, ed, rd = decodifica(s, rd)
        r.append((b, k, ec, ed))
    return r


def nombre(byte, k):
    return f"{'K' if k else 'D'}.{byte & 31:02d}.{byte >> 5}"


if __name__ == "__main__":
    rtl = Path(__file__).parent / "rtl"
    rom = [palabra_rom(s) for s in range(1024)]
    (rtl / "dec_tabla.hex").write_text("".join(f"{v:03x}\n" for v in rom))
    lineas = ",\n".join("    " + ", ".join(f'"{v:011b}"' for v in rom[i:i + 6]) for i in range(0, 1024, 6))
    (rtl / "dec_tabla_pkg.vhd").write_text(
        "-- Generado por modelo.py: tabla del decodificador 8b/10b, {válido RD-, válido RD+, k, byte}.\n"
        "library ieee;\nuse ieee.std_logic_1164.all;\n\npackage dec_tabla_pkg is\n"
        "  type rom_t is array (0 to 1023) of std_logic_vector(10 downto 0);\n"
        f"  constant DEC_TABLA : rom_t := (\n{lineas});\nend package;\n")
    print(len(TABLA), "símbolos válidos")
