"""Valida la regla de clasificación de fallos de ia/experimento.py con errores inyectados a mano en 17a y 02a.

Cada mutante cambia una línea del RTL humano para reproducir un error típico de la IA; se simula con el mismo banco
y se clasifica con la misma regla que el experimento. Si la regla acierta, el tipo coincide con el esperado.
Escribe evidencia/17-clasificador.json.   Uso (desde repo/): ~/.venvs/fpga/bin/python ia/valida_clasificador.py
"""
import json
import shutil
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / "ia"))
import experimento as X  # noqa: E402

# diseño: (id del prompt, fuente) y sus mutantes: nombre: (texto original, texto mutado, tipo esperado, qué imita)
DISENOS = {"17a": ("17a-media-exp", "hdl/17a-media-exp/rtl/media_exp.v"), "02a": ("02a-mac", "hdl/02a-mac/rtl/mac.v")}
MUTANTES_02A = {
    "mac_sin_signed": ("reg signed [WA-1:0] ar;", "reg [WA-1:0] ar;", "signo", "a sin signed: producto sin signo"),
    "mac_latencia": ("val <= rst ? 1'b0 : en2;", "val <= rst ? 1'b0 : en1;", "latencia", "val un ciclo antes"),
    "mac_anchura": ("reg signed [WA+WB-1:0] p;", "reg signed [WA+WB-2:0] p;", "anchura", "producto con un bit menos"),
    "mac_reset": ("    if (rst)\n      acc <= 0;\n    else if (en2)", "    if (en2)", "reset", "acc sin reset"),
}
MUTANTES = {
    "reset_acc": ("acc   <= 0;", "", "reset", "olvida borrar el acumulador con rst"),
    "latencia_val": ("y_val <= v1;", "y_val <= x_val;", "latencia", "y_val con un registro de menos"),
    "latencia_y": ("y <= red >>> G;", "y <= (acc + (dif >>> K) + (1 << (G - 1))) >>> G;", "latencia",
                   "y con el acumulador nuevo, un ciclo antes"),
    "desplaza_logico": ("(dif >>> K)", "(dif >> K)", "signo", ">> lógico en vez de >>> aritmético"),
    "sin_signed": ("wire signed [W+G:0]   dif", "wire [W+G:0] dif", "signo", "la diferencia sin signed"),
    "anchura_dif": ("wire signed [W+G:0]   dif", "wire signed [W+G-1:0] dif", "anchura",
                    "la diferencia sin el bit de más"),
    "redondeo": ("acc + (1 << (G - 1))", "acc", "otro", "trunca en vez de redondear (±1 LSB)"),
    "reset_y": ("acc   <= 0;", "acc   <= 0;\n            y     <= 0;", None, "pone reset a y: inocuo, debe pasar"),
}


def main() -> int:
    res = {}
    for clave, muts in (("17a", MUTANTES), ("02a", MUTANTES_02A)):
        pid, fuente = DISENOS[clave]
        e = next(p for p in X.prompts() if p["id"] == pid)
        orig = (REPO / fuente).read_text(encoding="utf-8")
        for nombre, (a, b, esperado, que) in muts.items():
            assert a in orig, nombre
            codigo = orig.replace(a, b)
            dir_k, dir_c = X.CONSTR / "mutantes" / nombre, X.CONSTR / "mutantes-c" / nombre
            shutil.rmtree(dir_c, ignore_errors=True)
            copia, cfg, _ = X.prepara(e, dir_k, codigo, "verilog")
            ok, err, av = X.compila(copia, cfg, dir_c / "compila")
            sim = X.simula(copia, dir_c, 600, vcd=True) if ok else {"simulacion": {}, "log": err}
            it = {"pasa": X.pasa(sim), "compila": ok, "avisos_anchura": av, "sintetizable": True,
                  "errores_sim": X.extracto_sim(sim["log"])}
            if ok and not it["pasa"]:
                it["vcd"] = X.diagnostico(e, cfg, dir_c, 600)
            tipo = X.clasifica(e, codigo, it)
            res[nombre] = {"diseno": pid, "imita": que, "esperado": esperado, "obtenido": tipo,
                           "acierta": tipo == esperado,
                           "pruebas_que_fallan": sum(v["fallan"] for v in sim.get("simulacion", {}).values()),
                           "vcd": it.get("vcd")}
            print(nombre, esperado, "->", tipo, flush=True)
            shutil.rmtree(dir_k, ignore_errors=True)
            shutil.rmtree(dir_c, ignore_errors=True)
    (REPO / "evidencia" / "17-clasificador.json").write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n",
                                                             encoding="utf-8")
    return 0 if all(r["acierta"] for r in res.values()) else 1


if __name__ == "__main__":
    sys.exit(main())
