"""Textos que pisan el dibujo en las figuras del libro.

Ejecuta los scripts de figuras/ con Figure.savefig interceptado: antes de guardar, dibuja la figura y mide en
píxeles la caja de cada texto visible (etiquetas, anotaciones, leyendas, marcas de los ejes) y la compara con:
  - texto-texto: dos textos que se tocan (intersección > 10 % del menor);
  - texto-línea: una curva, una flecha o un borde que cruza la caja del texto (se muestrea el trazo);
  - texto-caja: un texto que se sale a medias de un rectángulo o una caja redondeada (dentro del todo está bien);
  - leyenda: la caja de la leyenda tapa datos de su panel;
  - fuera: el texto se sale de la figura y quedaría cortado;
  - tramo: en los diseños de bloques de herramientas/bd_dibujo.py, dos redes distintas con un tramo de línea en
    común (una montada sobre otra), que la figura calcula al trazar las conexiones.
Escribe evidencia/solapes.json (una entrada por PNG) y un resumen en pantalla.

Uso: python herramientas/solapes.py [NN ...]        (sin números: todos los capítulos)
"""
from __future__ import annotations

import importlib.util
import json
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
from matplotlib.figure import Figure  # noqa: E402
from matplotlib.legend import Legend  # noqa: E402
from matplotlib.lines import Line2D  # noqa: E402
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch, Patch, Rectangle  # noqa: E402
from matplotlib.text import Annotation, Text  # noqa: E402

REPO = Path(__file__).resolve().parents[1]
FIGURAS = REPO / "figuras"
MARGEN = 1.0          # píxeles que se encoge cada caja de texto antes de comparar (a 100 ppp)
MIN_TEXTO = 0.10      # fracción del texto menor que tiene que solaparse para contar
PPP = 100


def _marcas_invisibles(fig):
    """Etiquetas de marcas que matplotlib crea fuera del rango visible: no se dibujan."""
    todas, visibles = set(), set()
    for ax in fig.axes:
        for eje in (ax.xaxis, ax.yaxis):
            for tk in eje.get_major_ticks() + eje.get_minor_ticks():
                todas.update((id(tk.label1), id(tk.label2)))
            if not ax.axison or not eje.get_visible():
                continue
            for tk in eje._update_ticks():
                visibles.update((id(tk.label1), id(tk.label2)))
    return todas - visibles


def _cajas_texto(fig):
    r = fig.canvas.get_renderer()
    ocultas = _marcas_invisibles(fig)
    out = []
    for t in fig.findobj(Text):
        if id(t) in ocultas:
            continue
        if not t.get_visible() or not t.get_text().strip() or t.axes is None and t.figure is None:
            continue
        if isinstance(t, Annotation) and not t.get_text().strip():
            continue
        try:
            bb = t.get_window_extent(r)
        except Exception:
            continue
        if bb.width < 1 or bb.height < 1:
            continue
        out.append((t, bb.expanded(1, 1).padded(-MARGEN)))
    return out


def _es_marca(t):
    """Marcas y etiquetas de los ejes: solo cuentan frente a otros textos y frente a la figura."""
    ax = t.axes
    if ax is None:
        return False
    return t in ax.get_xticklabels() + ax.get_yticklabels() or t in (ax.xaxis.label, ax.yaxis.label) \
        or t is ax.xaxis.get_offset_text() or t is ax.yaxis.get_offset_text()


def _trazo(artist, r):
    """Puntos del trazo en píxeles, densamente muestreados."""
    try:
        if isinstance(artist, Line2D):
            if artist.get_linestyle() in ("None", "", " ") and artist.get_marker() in ("None", None, "", " "):
                return None
            xy = artist.get_transform().transform(np.column_stack(artist.get_data(orig=False)).astype(float))
        else:
            path = artist.get_path()
            tr = artist.get_transform()
            if isinstance(artist, FancyArrowPatch):
                path = artist._get_path_in_displaycoord()
                path = path[0] if isinstance(path, (list, tuple)) else path
                tr = None
            pts = path.interpolated(40).vertices if len(path.vertices) < 400 else path.vertices
            xy = tr.transform(pts) if tr is not None else pts
    except Exception:
        return None
    xy = xy[np.all(np.isfinite(xy), axis=1)]
    if len(xy) < 2:
        return xy
    recorte = artist.axes.get_window_extent(r) if artist.get_clip_on() and artist.axes is not None else None
    seg = np.diff(xy, axis=0)
    n = np.maximum(1, (np.hypot(seg[:, 0], seg[:, 1]) / 1.5).astype(int))
    if n.sum() > 200000:
        return xy
    trozos = [xy[i] + np.outer(np.arange(n[i]) / n[i], seg[i]) for i in range(len(seg))]
    pts = np.vstack(trozos + [xy[-1:]])
    if recorte is not None:   # lo que se sale del panel no se dibuja
        pts = pts[(pts[:, 0] >= recorte.x0) & (pts[:, 0] <= recorte.x1) & (pts[:, 1] >= recorte.y0)
                  & (pts[:, 1] <= recorte.y1)]
    return pts


def _dentro(pts, bb):
    return np.count_nonzero((pts[:, 0] > bb.x0) & (pts[:, 0] < bb.x1) & (pts[:, 1] > bb.y0) & (pts[:, 1] < bb.y1))


def revisar(fig) -> list[dict]:
    fig.set_dpi(PPP)
    fig.canvas.draw()
    r = fig.canvas.get_renderer()
    W, H = fig.bbox.width, fig.bbox.height
    textos = _cajas_texto(fig)
    problemas = list(getattr(fig, "_bd_tramos", []))   # bd_dibujo.py: dos redes con un tramo en común

    def nota(tipo, t, detalle):
        problemas.append({"tipo": tipo, "texto": t.get_text().strip()[:60], "detalle": detalle})

    # fuera de la figura (salvo si despeje.py la guarda con bbox_inches="tight")
    for t, bb in textos:
        if getattr(fig, "_despeje_fuera", False):
            break
        if bb.x0 < -1 or bb.y0 < -1 or bb.x1 > W + 1 or bb.y1 > H + 1:
            nota("fuera", t, "se sale de la figura")
    # texto-texto
    for i in range(len(textos)):
        ti, bi = textos[i]
        for j in range(i + 1, len(textos)):
            tj, bj = textos[j]
            ix = min(bi.x1, bj.x1) - max(bi.x0, bj.x0)
            iy = min(bi.y1, bj.y1) - max(bi.y0, bj.y0)
            if ix > 0 and iy > 0:
                menor = min(bi.width * bi.height, bj.width * bj.height)
                if ix * iy > MIN_TEXTO * menor:
                    nota("texto-texto", ti, f"pisa «{tj.get_text().strip()[:40]}»")
    # trazos: líneas de datos, flechas y bordes de cajas
    trazos = []
    for a in fig.findobj(lambda x: isinstance(x, (Line2D, Patch)) and x.get_visible()):
        if a.axes is not None and a in (a.axes.patch,):
            continue
        if isinstance(a, Line2D) and a.axes is not None and (a in a.axes.get_xgridlines() + a.axes.get_ygridlines()
                                                             or a.get_gid() == "rejilla"):
            continue
        if isinstance(a, Patch) and not isinstance(a, FancyArrowPatch):
            if a.get_linewidth() == 0 or a.get_edgecolor()[3] == 0:
                continue
            if a.axes is None or any(a is s for s in a.axes.spines.values()):
                continue
        if any(isinstance(p, Legend) for p in _padres(a)):
            continue
        pts = _trazo(a, r)
        if pts is not None and len(pts):
            trazos.append((a, pts))
    for t, bb in textos:
        if _es_marca(t) or any(isinstance(p, Legend) for p in _padres(t)):
            continue
        propio = t.arrow_patch if isinstance(t, Annotation) else None
        halo = bool(t.get_path_effects())   # con halo blanco se lee encima de una línea
        for a, pts in trazos:
            if a is propio or halo and not isinstance(a, (Rectangle, FancyBboxPatch)):
                continue
            k = _dentro(pts, bb)
            if k == 0:
                continue
            if isinstance(a, FancyBboxPatch) or isinstance(a, Rectangle) and a.axes is not None and not a.axes.axison:
                ext = a.get_window_extent(r)
                del_todo = bb.x0 >= ext.x0 and bb.x1 <= ext.x1 and bb.y0 >= ext.y0 and bb.y1 <= ext.y1
                if del_todo and k <= 2:
                    continue
                nota("texto-caja", t, "cruza el borde de una caja")
            elif isinstance(a, FancyArrowPatch):
                nota("texto-línea", t, "una flecha lo cruza")
            elif k >= 3:
                nota("texto-línea", t, f"una línea lo cruza ({k} px)")
    # leyendas sobre datos
    for ax in fig.axes:
        lg = ax.get_legend()
        if lg is None or not lg.get_visible():
            continue
        bb = lg.get_window_extent(r).padded(-2)
        for ln in ax.get_lines():
            if ln.get_visible() and ln.get_label() and not ln.get_label().startswith("_") or ln.get_visible():
                pts = _trazo(ln, r)
                if pts is not None and len(pts) and _dentro(pts, bb) >= 3:
                    problemas.append({"tipo": "leyenda", "texto": "leyenda", "detalle": "tapa una curva"})
                    break
    # quitar duplicados exactos
    vistos, unicos = set(), []
    for p in problemas:
        k = (p["tipo"], p["texto"], p["detalle"])
        if k not in vistos:
            vistos.add(k)
            unicos.append(p)
    return unicos


def _padres(a):
    out = []
    p = getattr(a, "_parent_figure", None)
    x = a
    for _ in range(6):
        x = getattr(x, "_legend", None) or getattr(x, "axes", None) and None or getattr(x, "figure", None) and None
        break
    # matplotlib no guarda el padre: la leyenda se reconoce por sus hijos
    for ax in (a.figure.axes if a.figure else []):
        lg = ax.get_legend()
        if lg is not None and a in lg.findobj():
            out.append(lg)
    for lg in (a.figure.legends if a.figure else []):
        if a in lg.findobj():
            out.append(lg)
    return out


RESULTADOS: dict[str, list[dict]] = {}
_savefig = Figure.savefig


def _savefig_revisado(self, fname, *a, **k):
    dpi = self.dpi
    try:
        RESULTADOS[Path(str(fname)).name] = revisar(self)
    except Exception as e:  # una figura rara no para la revisión
        RESULTADOS[Path(str(fname)).name] = [{"tipo": "error", "texto": "", "detalle": repr(e)[:200]}]
    self.set_dpi(dpi)
    return _savefig(self, fname, *a, **k)


def ejecutar(script: Path):
    spec = importlib.util.spec_from_file_location(f"fig_{script.stem}", script)
    m = importlib.util.module_from_spec(spec)
    sys.argv = [str(script)]
    spec.loader.exec_module(m)
    tabla = getattr(m, "FIG", None) or getattr(m, "GRAFICAS", None) or getattr(m, "FIGURAS", None)
    if tabla:
        for f in tabla.values():
            try:
                f()
            except Exception as e:
                RESULTADOS[f"{script.stem}:{f.__name__}"] = [{"tipo": "error", "texto": "", "detalle": repr(e)[:200]}]
            plt.close("all")


def main(argv):
    Figure.savefig = _savefig_revisado
    capitulos = {f"{int(x):02d}" for x in argv}
    salida = REPO / "evidencia" / "solapes.json"
    previo = json.loads(salida.read_text(encoding="utf-8")) if salida.exists() and capitulos else {}
    sys.path.insert(0, str(REPO))
    sys.path.insert(0, str(FIGURAS))
    for s in sorted(FIGURAS.glob("[0-9][0-9]_*.py")):
        if capitulos and s.name[:2] not in capitulos:
            continue
        print("…", s.name, flush=True)
        try:
            ejecutar(s)
        except Exception as e:
            RESULTADOS[s.name] = [{"tipo": "error", "texto": "", "detalle": repr(e)[:200]}]
    if capitulos:
        previo = {k: v for k, v in previo.items() if k[:2] not in capitulos}
    previo.update(RESULTADOS)
    salida.write_text(json.dumps(dict(sorted(previo.items())), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    malas = {k: v for k, v in RESULTADOS.items() if v}
    print(f"{len(RESULTADOS)} figuras revisadas, {len(malas)} con problemas")
    for k, v in sorted(malas.items()):
        print(f"  {k}: " + "; ".join(f"{p['tipo']} «{p['texto']}» {p['detalle']}" for p in v[:4])
              + (f" (+{len(v) - 4})" if len(v) > 4 else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
