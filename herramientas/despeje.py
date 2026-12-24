"""Aparta los textos que pisan el dibujo antes de guardar cada figura.

Cada script de figuras/ lo importa (`from herramientas import despeje`). Al importarse envuelve Figure.savefig:
antes de guardar mide la figura con herramientas/solapes.py y, para cada etiqueta o anotación que una línea, una
flecha u otro texto cruza,
  1. prueba desplazamientos pequeños (hasta 0,3 in) y se queda con el primero sin conflictos, dentro de su panel;
  2. si no hay ninguno, le pone un halo blanco (el texto se lee sobre la línea);
las leyendas que tapan una curva se recolocan en la esquina más libre del panel o, si no hay, encima;
y si algún texto se sale de la figura, se guarda con bbox_inches="tight". Antes, todo texto de menos de 7 pt sube a 7.
Los textos dentro de una caja (diagramas de bloques) no se mueven: si no caben, lo dice solapes.py.
"""
from __future__ import annotations

import math

import numpy as np
from matplotlib import patheffects
from matplotlib.figure import Figure
from matplotlib.lines import Line2D
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch, Patch, Rectangle
from matplotlib.text import Annotation

from herramientas import solapes as S

PPP = S.PPP
RADIOS = (3, 5, 8, 12, 16, 21, 26, 30)     # píxeles a 100 ppp (0,3 in como mucho)
ANGULOS = [k * math.pi / 6 for k in (0, 6, 3, 9, 1, 11, 5, 7, 2, 4, 8, 10)]   # primero derecha, izquierda, arriba, abajo
HALO = [patheffects.withStroke(linewidth=2.4, foreground="white")]


def _trazos(fig, r):
    out = []
    for a in fig.findobj(lambda x: isinstance(x, (Line2D, Patch)) and x.get_visible()):
        if a.axes is not None and a is a.axes.patch:
            continue
        if isinstance(a, Line2D) and a.axes is not None and a in a.axes.get_xgridlines() + a.axes.get_ygridlines():
            continue
        if isinstance(a, Patch) and not isinstance(a, FancyArrowPatch):
            if a.get_linewidth() == 0 or a.get_edgecolor()[3] == 0:
                continue
            if a.axes is None or any(a is s for s in a.axes.spines.values()):
                continue
        if S._padres(a):
            continue
        pts = S._trazo(a, r)
        if pts is not None and len(pts):
            out.append((a, pts))
    return out


def _es_caja(a):
    """Caja de un diagrama de bloques (no una franja sombreada ni una barra de una gráfica)."""
    if isinstance(a, FancyArrowPatch) or not isinstance(a, (Rectangle, FancyBboxPatch)):
        return False
    return isinstance(a, FancyBboxPatch) or a.axes is not None and not a.axes.axison


def _dentro_de(bb, c):
    return bb.x0 >= c.x0 - 1 and bb.x1 <= c.x1 + 1 and bb.y0 >= c.y0 - 1 and bb.y1 <= c.y1 + 1


def _encoger(t, r, cajas, minimo=7.0):
    """Un texto que asoma por el borde de la caja que lo contiene casi entero: letra más pequeña, hasta 7 pt."""
    bb = t.get_window_extent(r)
    c = [c for c in cajas if c.x0 <= (bb.x0 + bb.x1) / 2 <= c.x1 and c.y0 <= (bb.y0 + bb.y1) / 2 <= c.y1]
    if not c or _dentro_de(bb.padded(-S.MARGEN), c[0]):
        return
    c = min(c, key=lambda x: x.width * x.height)
    tam = t.get_fontsize()
    while tam > minimo:
        tam = max(minimo, tam - 0.25)
        t.set_fontsize(tam)
        if _dentro_de(t.get_window_extent(r).padded(-S.MARGEN), c.padded(-1.5)):
            break


def _en_caja(bb, cajas):
    return any(bb.x0 >= c.x0 - 1 and bb.x1 <= c.x1 + 1 and bb.y0 >= c.y0 - 1 and bb.y1 <= c.y1 + 1 for c in cajas)


def _choques(t, bb, trazos, otras, limite):
    n = 0
    propio = t.arrow_patch if isinstance(t, Annotation) else None
    for a, pts in trazos:
        if a is propio:
            continue
        k = S._dentro(pts, bb)
        if k >= (1 if isinstance(a, FancyArrowPatch) else 3):
            n += 1
    for o in otras:
        if min(bb.x1, o.x1) - max(bb.x0, o.x0) > 0 and min(bb.y1, o.y1) - max(bb.y0, o.y0) > 0:
            n += 1
    if limite is not None and (bb.x0 < limite.x0 or bb.x1 > limite.x1 or bb.y0 < limite.y0 or bb.y1 > limite.y1):
        n += 1
    return n


def _mover(t, dx, dy, r):
    if isinstance(t, Annotation):
        tr = t._get_xy_transform(r, t.anncoords)
        x, y = tr.transform(t.xyann)
        t.xyann = tuple(tr.inverted().transform((x + dx, y + dy)))
    else:
        tr = t.get_transform()
        x, y = tr.transform(t.get_position())
        t.set_position(tuple(tr.inverted().transform((x + dx, y + dy))))


def _textos_moviles(fig):
    for t, bb in S._cajas_texto(fig):
        if S._es_marca(t) or S._padres(t) or t.axes is None:
            continue
        if t.axes.title is t or t in (t.axes._left_title, t.axes._right_title):
            continue
        yield t


MIN_PT = 7.0   # letra mínima del libro, impresa (las figuras no se reducen al maquetar)


def despejar(fig) -> None:
    from matplotlib.text import Text
    for t in fig.findobj(Text):
        if t.get_text().strip() and t.get_fontsize() < MIN_PT:
            t.set_fontsize(MIN_PT)
    dpi = fig.dpi
    fig.set_dpi(PPP)
    fig.canvas.draw()
    r = fig.canvas.get_renderer()
    trazos = _trazos(fig, r)
    cajas = [a.get_window_extent(r) for a, _ in trazos if _es_caja(a)]
    moviles = list(_textos_moviles(fig))
    fijos = [bb for t, bb in S._cajas_texto(fig) if t not in moviles]
    for t in moviles:
        _encoger(t, r, cajas)
        bb = t.get_window_extent(r).padded(-S.MARGEN)
        if _en_caja(bb, cajas) or any(c.x0 <= (bb.x0 + bb.x1) / 2 <= c.x1 and c.y0 <= (bb.y0 + bb.y1) / 2 <= c.y1
                                      for c in cajas):
            continue
        otras = fijos + [o.get_window_extent(r).padded(-S.MARGEN) for o in moviles if o is not t]
        panel = t.axes.get_window_extent(r) if t.get_clip_on() else fig.bbox
        if _choques(t, bb, trazos, otras, None) == 0:
            continue
        hecho = False
        for rad in RADIOS:
            for ang in ANGULOS:
                dx, dy = rad * math.cos(ang), rad * math.sin(ang)
                nb = bb.translated(dx, dy)
                if _choques(t, nb, trazos, otras, panel.padded(2)) == 0:
                    _mover(t, dx, dy, r)
                    hecho = True
                    break
            if hecho:
                break
        if not hecho:
            t.set_path_effects(HALO)
    # leyendas
    for ax in fig.axes:
        lg = ax.get_legend()
        if lg is None or not lg.get_visible() or lg.get_bbox_to_anchor() is not ax.bbox and lg._bbox_to_anchor:
            continue
        lineas = [S._trazo(ln, r) for ln in ax.get_lines() if ln.get_visible()]
        lineas = [p for p in lineas if p is not None and len(p)]

        def tapa():
            fig.canvas.draw()
            bb = lg.get_window_extent(r).padded(-2)
            return sum(S._dentro(p, bb) for p in lineas)

        if tapa() < 3:
            continue
        mejor, cuanto = lg._loc, tapa()
        for loc in (1, 2, 3, 4, 9, 8, 6, 7, 10, 5):
            lg.set_loc(loc)
            c = tapa()
            if c < cuanto:
                mejor, cuanto = loc, c
            if c < 3:
                break
        if cuanto >= 3:
            n = len(lg.get_texts())
            nuevo = ax.legend(lg.legend_handles, [x.get_text() for x in lg.get_texts()], loc="lower center",
                              bbox_to_anchor=(0.5, 1.0), ncols=max(1, min(n, 3)), frameon=lg.get_frame_on(),
                              fontsize=lg.get_texts()[0].get_fontsize() if n else None,
                              handlelength=lg.handlelength, columnspacing=1.0, borderaxespad=0.2)
            fig.canvas.draw()
            if ax.get_title():
                alto = nuevo.get_window_extent(r).height / ax.get_window_extent(r).height
                ax._autotitlepos = False   # si no, matplotlib lo vuelve a bajar al dibujar
                ax.title.set_y(1.0 + alto + 0.02)
        else:
            lg.set_loc(mejor)
    fig.canvas.draw()
    fig._despeje_fuera = any(bb.x0 < -1 or bb.y0 < -1 or bb.x1 > fig.bbox.width + 1 or bb.y1 > fig.bbox.height + 1
                             for _, bb in S._cajas_texto(fig))
    fig.set_dpi(dpi)


_savefig = Figure.savefig


def _savefig_despejado(self, fname, *a, **k):
    despejar(self)
    if getattr(self, "_despeje_fuera", False) and "bbox_inches" not in k:
        k["bbox_inches"], k["pad_inches"] = "tight", 0.02
    return _savefig(self, fname, *a, **k)


if not getattr(Figure.savefig, "_despeje", False):
    _savefig_despejado._despeje = True
    Figure.savefig = _savefig_despejado
