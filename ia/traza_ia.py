"""Traza de un diseño generado por la IA bajo el banco de 17a, para dibujarla junto a la del diseño humano.

Reconstruye la copia aislada de un intento guardado en ia/generado/, lo simula con el banco de 17a (que guarda la
traza «17a-media-exp-escalon» en la copia) y la copia a evidencia/trazas/17a-ia-<modelo>-s<S>-k<K>.json.
Uso (desde repo/): ~/.venvs/fpga/bin/python ia/traza_ia.py qwen2.5-7b 1 1
"""
import shutil
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / "ia"))
import experimento as X  # noqa: E402


def main(modelo: str, semilla: str, intento: str) -> int:
    e = next(p for p in X.prompts() if p["id"] == "17a-media-exp")
    fuente = next((X.GENERADO / modelo / e["id"] / f"semilla-{semilla}" / f"intento-{intento}" / "rtl").glob("generado.*"))
    dir_k = X.CONSTR / "traza-ia" / "repo"
    dir_c = X.CONSTR / "traza-ia" / "c"
    shutil.rmtree(dir_c, ignore_errors=True)
    copia, cfg, _ = X.prepara(e, dir_k, fuente.read_text(encoding="utf-8"), "verilog")
    sim = X.simula(copia, dir_c, 600)
    traza = dir_k / "evidencia" / "trazas" / "17a-media-exp-escalon.json"
    if not traza.exists():
        print("sin traza:", sim.get("error"))
        return 1
    destino = REPO / "evidencia" / "trazas" / f"17a-ia-{modelo}-s{semilla}-k{intento}.json"
    shutil.copy(traza, destino)
    print(destino.relative_to(REPO))
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:4]))
