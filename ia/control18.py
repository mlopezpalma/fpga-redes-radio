"""Control del arnés de traducción del capítulo 18: la «traducción» es el otro fichero del propio libro.

Si el arnés está bien, todo pasa: un fallo de la IA no puede venir del arnés. Escribe evidencia/18-control.json.
Uso (desde repo/): ~/.venvs/fpga/bin/python ia/control18.py
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import experimento18 as E  # noqa: E402

X = E.X
res = []
for d in E.TRADUCE:
    for destino in ("vhdl", "verilog"):
        e = E.entrada_traduccion(d, destino)
        _, codigo = E.fuente(d, destino)
        dir_k = (E.REPO / ".construccion" / "ia18" / "control" / f"{d}-{destino}").resolve()
        copia, cfg, _ = X.prepara(e, dir_k, codigo, destino)
        ok, err, _ = X.compila(copia, cfg, dir_k / "_c" / "compila")
        sim = X.simula(copia, dir_k / "_c", 1200) if ok else {"simulacion": {}}
        r = {"diseno": d, "destino": destino, "compila": ok, "pasa": ok and X.pasa(sim),
             "pruebas": {k: [v["pasan"], v["fallan"]] for k, v in sim.get("simulacion", {}).items()}}
        res.append(r)
        print(d, destino, "PASA" if r["pasa"] else f"FALLA {err[:200]} {r['pruebas']}", flush=True)
(E.REPO / "evidencia" / "18-control.json").write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n",
                                                       encoding="utf-8")
print(sum(r["pasa"] for r in res), "de", len(res))
