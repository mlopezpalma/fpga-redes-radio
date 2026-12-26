"""«Lo que suele hacer mal» de los prompts de IA nuevos (IP, integración y ejercicios), medido con los modelos locales.

Imprime un JSON {fallos_<id>: texto}, con <id> el de cada prompt de ia/prompts/*.json de tipo ip, integracion o
ejercicio (guiones → guiones bajos). Si el experimento (ia/experimento.py) aún no lo ha medido, el texto dice que está
pendiente; el montaje para publicar lo exige medido (Manuel, 2026-12-24: prompts probados con qwen2.5-7b y llama3.1-8b).
"""
import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
RESULTADOS = REPO / "evidencia" / "ia24-prompts.json"   # lo escribe el experimento: {id: {"fallos": "texto", ...}}
PENDIENTE = "(pendiente del experimento con los modelos locales)"


def main() -> dict[str, str]:
    medidos = json.loads(RESULTADOS.read_text(encoding="utf-8")) if RESULTADOS.exists() else {}
    out = {}
    for f in sorted((REPO / "ia" / "prompts").glob("*.json")):
        for p in json.loads(f.read_text(encoding="utf-8")):
            if p.get("tipo") in ("ip", "integracion", "ejercicio", "sistema"):
                out["fallos_" + p["id"].replace("-", "_")] = medidos.get(p["id"], {}).get("fallos", PENDIENTE)
    return out


if __name__ == "__main__":
    print(json.dumps(main(), ensure_ascii=False))
