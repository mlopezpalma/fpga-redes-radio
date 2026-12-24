"""Experimentos del capítulo 18: traducir con IA un diseño que ya funciona, y medir los bancos de prueba con mutantes.

1. traduce: el modelo local recibe el Verilog del libro y lo devuelve en VHDL-2008 (o al revés), con la misma entidad;
   el banco cocotb del libro juzga la traducción (GHDL o Icarus). Mismo arnés, opciones, semillas e intentos que el
   experimento del capítulo 17 (ia/experimento.py): solo cambia el mensaje inicial.
2. mutantes: se generan mutantes del Verilog del libro (un operador, una constante o una condición cambiados) y se
   cuenta cuántos mata el banco del libro.
3. banco-ia: el modelo escribe un banco cocotb desde la especificación (el prompt del capítulo) y el modelo.py; se
   ejecuta contra el diseño correcto (¿falsa alarma?) y contra los mismos mutantes.

Uso (desde repo/):
  ~/.venvs/fpga/bin/python ia/experimento18.py traduce [--ids 17a-media-exp] [--modelos qwen2.5-7b] [--semillas 1]
  ~/.venvs/fpga/bin/python ia/experimento18.py mutantes
  ~/.venvs/fpga/bin/python ia/experimento18.py banco-ia
  ~/.venvs/fpga/bin/python ia/experimento18.py resumen        # escribe evidencia/18-ia-experimento.json
"""
from __future__ import annotations

import json
import random
import re
import shutil
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import experimento as X  # noqa: E402
import yaml  # noqa: E402

REPO = X.REPO
GEN18 = X.IA / "generado18"
EVID = REPO / "evidencia" / "18-ia-experimento.json"

# diseños de un solo fichero con Verilog y VHDL que pasan el banco: de 34 a 137 líneas
TRADUCE = ["08b-producto-q", "17a-media-exp", "37c-aleatorizador", "46a-mod-qpsk", "02a-mac", "05b-fifo-sincrona",
           "43a-nco", "09a-arbitro", "34c-crc", "26a-fir", "27a-biquad", "38b-pid", "60a-cfar", "37a-hamming",
           "35a-udp"]
# diseños para los mutantes y los bancos escritos por la IA
MUTA = ["17a-media-exp", "05b-fifo-sincrona", "34c-crc", "38b-pid", "43a-nco", "26a-fir", "18a-integrador"]
MAX_MUTANTES = 30

# ---------------------------------------------------------------- 1. traducción


def fuente(diseno: str, leng: str) -> tuple[str, str]:
    cfg = yaml.safe_load((REPO / "hdl" / diseno / "fpga.yaml").read_text(encoding="utf-8"))
    lista = cfg["verilog"] if leng == "verilog" else cfg["vhdl"]
    f = [x for x in lista if x.startswith("rtl/")][0]
    return f, (REPO / "hdl" / diseno / f).read_text(encoding="utf-8")


def entrada_traduccion(diseno: str, destino: str) -> dict:
    cfg = yaml.safe_load((REPO / "hdl" / diseno / "fpga.yaml").read_text(encoding="utf-8"))
    origen = "vhdl" if destino == "verilog" else "verilog"
    _, codigo = fuente(diseno, origen)
    top = cfg["top"]
    if destino == "vhdl":
        p = (f"Traduce a VHDL-2008 este módulo Verilog `{top}`. La entidad se llama igual, con los mismos puertos, "
             "los mismos nombres y anchos, y los parámetros como genéricos con los mismos valores por defecto. "
             "Debe comportarse igual ciclo a ciclo: mismo reset síncrono, misma latencia y los mismos valores en "
             "cada salida. Usa ieee.numeric_std. Si lee tablas con $readmemh, léelas del mismo fichero .hex con "
             "std.textio.")
    else:
        # el arnés decide el lenguaje por los primeros 90 caracteres: «VHDL» no puede salir antes
        p = (f"Traduce a Verilog-2005 sintetizable el diseño `{top}` de abajo, que está escrito en VHDL-2008. "
             "El módulo se llama igual, con los mismos "
             "puertos, los mismos nombres y anchos, y los genéricos como parámetros con los mismos valores por "
             "defecto. Debe comportarse igual ciclo a ciclo: mismo reset síncrono, misma latencia y los mismos "
             "valores en cada salida. Si lee tablas de un fichero .hex, usa $readmemh con el mismo fichero.")
    leng_cab = "VHDL" if destino == "vhdl" else "Verilog"
    return {"id": f"{diseno}>{destino}", "capitulo": 18, "banco": f"hdl/{diseno}",
            "prompt": f"[{leng_cab}] " + p, "codigo": codigo, "origen": origen, "destino": destino}


def mensaje_traduccion(e: dict) -> str:
    etq = "vhdl" if e["origen"] == "vhdl" else "verilog"
    return e["prompt"] + f"\n\n```{etq}\n{e['codigo']}\n```\n"


def traduce(ids, modelos, semillas) -> None:
    X.GENERADO = GEN18 / "traduce"
    X.CONSTR = REPO / ".construccion" / "ia18"
    X.mensaje_inicial = lambda e: mensaje_traduccion(e) if "codigo" in e else X.mensaje_inicial_orig(e)
    for s in semillas:
        for m in modelos:
            for d in ids:
                for destino in ("vhdl", "verilog"):
                    e = entrada_traduccion(d, destino)
                    reg = X.GENERADO / m / e["id"] / f"semilla-{s}" / "registro.json"
                    if reg.exists() and json.loads(reg.read_text(encoding="utf-8")).get("fin"):
                        continue
                    ev = REPO / "evidencia" / f"{d}.json"
                    t_orig = sum(v.get("segundos", 5) for v in json.loads(ev.read_text())["simulacion"].values())
                    try:
                        X.ejecuta(e, m, s, int(max(240, 8 * t_orig)))
                    except Exception as x:   # noqa: BLE001
                        print(f"  {m} {e['id']} s{s}: ERROR DEL EXPERIMENTO {type(x).__name__}: {x}", flush=True)


X.mensaje_inicial_orig = X.mensaje_inicial
# X._ejecuta ya tolera bytes que no son UTF-8 en la salida de GHDL y pone el tope de memoria (X.MEMORIA_MAX) a
# iverilog, vvp, GHDL, cocotb y yosys: si lo supera, el intento queda como «memoria agotada al compilar/simular».

# ---------------------------------------------------------------- 2. mutantes

OPERADORES = [(r"(?<![<>=!+\-])\+(?![+=:])", "-"), (r"(?<![<>=!\-])-(?![->=:])", "+"),
              (r"(?<![<>=!])<(?![<=])", "<="), (r"<=(?=\s*[\w(\-])(?<!<<=)", "<"), (r"(?<![<>=!-])>(?![>=])", ">="),
              (r"(?<![<>=!])>=", ">"), (r"==", "!="), (r"!=", "=="), (r"(?<![&])&(?![&])", "|"),
              (r"(?<![|])\|(?![|])", "&"), (r"&&", "||"), (r"\|\|", "&&"), (r">>>", ">>"), (r"(?<!<)<<(?!<)", ">>"),
              (r"(?<!>)>>(?!>)", "<<"), (r"\^", "&")]


def _zona_logica(linea: str) -> bool:
    """Líneas de lógica: ni declaraciones, ni comentarios, ni directivas."""
    t = linea.strip()
    return bool(t) and not re.match(r"(//|`|module\b|input\b|output\b|parameter\b|localparam\b|reg\b|wire\b|"
                                    r"integer\b|initial\b|\$|\)|\(|endmodule)", t)


def mutantes(codigo: str, n: int, semilla: int = 18) -> list[dict]:
    """Mutantes de primer orden: un operador, una constante entera ±1, una condición negada o un reset cambiado."""
    lineas = codigo.split("\n")
    cands = []
    formal = False   # las propiedades de `ifdef FORMAL no llegan al simulador: un mutante ahí vive siempre
    for i, l in enumerate(lineas):
        sin_com = l.split("//")[0]
        if re.match(r"\s*`ifdef\s+FORMAL\b", sin_com):
            formal = True
        elif formal and re.match(r"\s*`endif\b", sin_com):
            formal = False
        if formal or not _zona_logica(sin_com):
            continue
        # en una asignación no bloqueante, '<=' no es un operador: se enmascara
        cuerpo = re.sub(r"^(\s*[\w\[\]:{}, ]+)<=", lambda m: m.group(1) + "\0\0", sin_com)
        for patron, nuevo in OPERADORES:
            for m in re.finditer(patron, cuerpo):
                cands.append(("operador", i, m.start(), m.end(), nuevo, m.group(0)))
        for m in re.finditer(r"(?<![\w'.])(\d+)(?![\w'.])", cuerpo):
            v = int(m.group(1))
            cands.append(("constante", i, m.start(), m.end(), str(v + 1), m.group(0)))
            if v > 0:
                cands.append(("constante", i, m.start(), m.end(), str(v - 1), m.group(0)))
        m = re.search(r"\bif\s*\((.*)\)", cuerpo)
        if m:
            cands.append(("condicion", i, m.start(1), m.end(1), f"!({m.group(1)})", m.group(1)))
    rnd = random.Random(semilla)
    rnd.shuffle(cands)
    res, vistos = [], set()
    for tipo, i, a, b, nuevo, viejo in cands:
        l = lineas[i]
        mutada = l[:a] + nuevo + l[b:]
        if (i, mutada) in vistos:
            continue
        vistos.add((i, mutada))
        otra = lineas[:i] + [mutada] + lineas[i + 1:]
        res.append({"tipo": tipo, "linea": i + 1, "antes": viejo, "despues": nuevo, "codigo": "\n".join(otra)})
        if len(res) >= n:
            break
    return res


def prueba_mutante(diseno: str, codigo: str, dir_k: Path, banco: tuple[str, str] | None = None) -> dict:
    """Simula `codigo` (Verilog que sustituye al módulo del libro) con el banco del libro o con uno dado."""
    e = {"id": diseno, "banco": f"hdl/{diseno}", "prompt": yaml.safe_load(
        (REPO / "hdl" / diseno / "fpga.yaml").read_text(encoding="utf-8"))["top"]}
    dir_k = dir_k.resolve()
    copia, cfg, _ = X.prepara(e, dir_k, codigo, "verilog")
    if banco is not None:
        nombre, texto = banco
        (copia / "tb" / nombre).write_text(texto, encoding="utf-8")
        cfg["pruebas"] = [f"tb/{nombre}"]
        cfg.pop("top_prueba", None)
        (copia / "fpga.yaml").write_text(yaml.safe_dump(cfg, allow_unicode=True, sort_keys=False), encoding="utf-8")
    dir_c = dir_k / "_c"
    ok, err, _ = X.compila(copia, cfg, dir_c / "compila")
    if not ok:
        return {"compila": False} | ({"memoria_agotada": "compilar"} if X.MEMORIA_AGOTADA in err else {})
    ev = REPO / "evidencia" / f"{diseno}.json"
    t_orig = sum(v.get("segundos", 5) for k, v in json.loads(ev.read_text())["simulacion"].items() if "icarus" in k)
    t0 = time.time()
    s = X.simula(copia, dir_c, int(max(120, 6 * t_orig)))
    sim = s.get("simulacion", {})
    if s["memoria_agotada"]:
        return {"compila": True, "pasa": False, "memoria_agotada": "simular", "segundos": round(time.time() - t0, 1)}
    return {"compila": True, "pasa": X.pasa(s), "agotado": s["tiempo_agotado"], "segundos": round(time.time() - t0, 1),
            "pruebas": {k: [v["pasan"], v["fallan"]] for k, v in sim.items()},
            "error": (s.get("error") or "")[:300], "log": s["log"][-1500:] if not X.pasa(s) else ""}


def corre_mutantes() -> None:
    out = GEN18 / "mutantes"
    for d in MUTA:
        destino = out / d / "resultado.json"
        if destino.exists():
            continue
        f, codigo = fuente(d, "verilog")
        lista = mutantes(codigo, MAX_MUTANTES)
        res = []
        base = REPO / ".construccion" / "ia18" / "mut" / d
        for j, mu in enumerate(lista):
            r = prueba_mutante(d, mu["codigo"], base / f"m{j:02d}")
            res.append({k: v for k, v in mu.items() if k != "codigo"} | {"n": j} | r)
            estado = (f"memoria agotada al {r['memoria_agotada']}" if r.get("memoria_agotada") else
                      "no compila" if not r["compila"] else "vive" if r["pasa"] else "muerto")
            print(f"  {d} mutante {j}: {mu['tipo']} l.{mu['linea']} {mu['antes']!r}→{mu['despues']!r}: {estado}",
                  flush=True)
            (out / d / f"m{j:02d}.v").parent.mkdir(parents=True, exist_ok=True)
            (out / d / f"m{j:02d}.v").write_text(mu["codigo"], encoding="utf-8")
        shutil.rmtree(base, ignore_errors=True)
        destino.write_text(json.dumps({"diseno": d, "fuente": f, "mutantes": res}, indent=1, ensure_ascii=False)
                           + "\n", encoding="utf-8")

# ---------------------------------------------------------------- 3. bancos escritos por la IA


SISTEMA_BANCO = ("Eres un ingeniero de verificación de FPGA. Responde con un único fichero Python completo en un bloque "
                 "```python``` con pruebas cocotb 2.x (`@cocotb.test()`, `cocotb.start_soon(Clock(...).start())`, "
                 "`await RisingEdge(...)`), sin nada fuera del bloque.")


def prompt_banco(d: str) -> dict:
    cfg = yaml.safe_load((REPO / "hdl" / d / "fpga.yaml").read_text(encoding="utf-8"))
    spec = next((e["prompt"] for e in X.prompts() if e["banco"] == f"hdl/{d}"), None)
    if spec is None:
        spec = json.loads((X.IA / "prompts" / "18.json").read_text(encoding="utf-8"))[0]["prompt"]
    nombre = Path(cfg["pruebas"][0]).name
    modelo = (REPO / "hdl" / d / "modelo.py").read_text(encoding="utf-8")
    texto = (f"Esta es la especificación de un módulo `{cfg['top']}` que otra persona está escribiendo:\n\n"
             f"<<<\n{spec}\n>>>\n\nY este es su modelo de referencia en Python (modelo.py, importable desde el banco):"
             f"\n\n```python\n{modelo}\n```\n\nEscribe el banco de prueba cocotb `{nombre}` para el módulo "
             f"`{cfg['top']}`, ANTES de que exista el código: genera el reloj del puerto `{cfg['reloj']}`, aplica "
             "el reset, manda estímulos dirigidos (casos límite) y aleatorios con semilla fija, y compara cada salida "
             "con el modelo, bit a bit y ciclo a ciclo según la latencia de la especificación. Si una salida no "
             "coincide, la prueba debe fallar con un `assert` que diga el ciclo, el valor esperado y el obtenido.")
    return {"diseno": d, "nombre": nombre, "texto": texto}


def corre_banco_ia(modelos, semillas) -> None:
    out = GEN18 / "banco-ia"
    for s in semillas:
        for m in modelos:
            for d in MUTA:
                destino = out / m / d / f"semilla-{s}" / "resultado.json"
                if destino.exists():
                    continue
                destino.parent.mkdir(parents=True, exist_ok=True)
                p = prompt_banco(d)
                r = X.pide(m, [{"role": "system", "content": SISTEMA_BANCO}, {"role": "user", "content": p["texto"]}],
                           s)
                codigo = X.extrae(r["texto"], "amaranth")
                (destino.parent / p["nombre"]).write_text(codigo, encoding="utf-8")
                (destino.parent / "respuesta.txt").write_text(r["texto"], encoding="utf-8")
                base = REPO / ".construccion" / "ia18" / "bancoia" / m / d / f"s{s}"
                _, orig = fuente(d, "verilog")
                bueno = prueba_mutante(d, orig, base / "bueno", (p["nombre"], codigo))
                res = {"diseno": d, "modelo": m, "semilla": s, "segundos_generacion": r["segundos"],
                       "tokens": r["tokens"], "lineas": codigo.count("\n") + 1, "con_bueno": bueno, "mutantes": []}
                print(f"  banco-ia {m} {d} s{s}: con el diseño bueno "
                      f"{'pasa' if bueno.get('pasa') else 'FALLA'} ({r['segundos']} s)", flush=True)
                if bueno.get("pasa"):
                    for j, mu in enumerate(mutantes(orig, MAX_MUTANTES)):
                        rr = prueba_mutante(d, mu["codigo"], base / f"m{j:02d}", (p["nombre"], codigo))
                        res["mutantes"].append({"n": j, "compila": rr["compila"], "pasa": rr.get("pasa")}
                                               | {k: v for k, v in rr.items() if k == "memoria_agotada"})
                shutil.rmtree(base, ignore_errors=True)
                destino.write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")

# ---------------------------------------------------------------- 4. reparar con la primera discrepancia


def _valores(vcd: dict, senal: str, desde: int, hasta: int) -> list:
    ancho, vals = vcd[senal]
    res = []
    for v in vals[max(0, desde):hasta + 1]:
        x = X._entero(X._norma(v, ancho), ancho) if ancho > 1 else (int(v) if v in "01" else None)
        res.append("X" if x is None else x)
    return res


def discrepancia(e: dict, cfg: dict, dir_c: Path, tiempo: int) -> str:
    """El mensaje que el capítulo 17 pide al banco: prueba, flanco, salida esperada y obtenida, entradas de los
    cuatro flancos anteriores y lo que parece (latencia, signo, anchura, reset). Los valores esperados son los del
    diseño del libro bajo el mismo banco, que coinciden bit a bit con modelo.py."""
    base_h, hecho = X.vcd_humano(e, tiempo)
    nombre = (REPO / e["banco"]).name
    for prueba in cfg["pruebas"]:
        mod = Path(prueba).stem
        fg, fh = dir_c / nombre / f"icarus-{mod}" / "puertos.vcd", base_h / f"icarus-{mod}" / "puertos.vcd"
        if not (fg.exists() and fh.exists()):
            continue
        reloj = cfg.get("reloj", "clk")
        try:
            gen, hum = X.lee_vcd(fg, reloj), X.lee_vcd(fh, reloj)
            pts = hecho["puertos"].get(mod, {})
            r = X.compara_vcd(gen, hum, pts)
        except Exception:   # noqa: BLE001
            continue
        if not r.get("diverge"):
            continue
        c = r["ciclo"]
        lin = [f"Primera discrepancia con el modelo de referencia: prueba `{mod}`, flanco {c} desde el arranque."]
        for s_ in r["senales"]:
            esp, obt = _valores(hum, s_, c, c)[0], _valores(gen, s_, c, c)[0]
            lin.append(f"  salida {s_}: esperado {esp}, obtenido {obt}")
        a = max(0, c - 4)
        lin.append(f"Flancos {a} a {c}:")
        for n_, d_ in pts.items():
            if d_ == "input" and n_ in hum and n_ != reloj:
                lin.append(f"  entrada {n_}: {_valores(hum, n_, a, c)}")
        for n_, d_ in pts.items():
            if d_ == "output" and n_ in hum and n_ in gen:
                lin.append(f"  salida {n_}: esperada {_valores(hum, n_, a, c)}, obtenida {_valores(gen, n_, a, c)}")
        pista = {"reset": "la salida no está definida (X): falta un reset o un valor en el reset síncrono",
                 "latencia": f"la salida obtenida es la esperada desplazada {r.get('desfase')} ciclo(s): "
                             "sobra o falta un registro",
                 "signo": f"la primera diferencia llega con la primera entrada negativa (flanco {r.get('evento')}):"
                          " revisa signed y >>>",
                 "anchura": "la primera diferencia llega con una entrada grande o un salto: un resultado intermedio"
                            " necesita más bits"}.get(r.get("tipo"))
        if pista:
            lin.append("Lo que parece: " + pista + ".")
        return "\n".join(lin)
    return ""


def puntos_de_partida() -> list[dict]:
    """Ejecuciones del capítulo 17 en Verilog con un intento que compila, se sintetiza y falla el banco: el primero."""
    res = []
    for f in sorted((X.IA / "generado").glob("*/*/semilla-*/registro.json")):
        r = json.loads(f.read_text(encoding="utf-8"))
        if r["lenguaje"] != "verilog" or not r.get("fin"):
            continue
        k = next((i for i in r["intentos"] if i["compila"] and i.get("sintetizable", True) and not i["pasa"]
                  and not i.get("tiempo_agotado")), None)
        if k:
            res.append({"modelo": r["modelo"], "id": r["id"], "semilla": r["semilla"], "intento": k["intento"],
                        "dir": f.parent / f"intento-{k['intento']}"})
    return res


def repara(pp: dict, condicion: str, intentos: int = 3) -> dict:
    e = next(x for x in X.prompts() if x["id"] == pp["id"])
    m, s = pp["modelo"], pp["semilla"]
    base = GEN18 / "repara" / condicion / m / e["id"] / f"semilla-{s}"
    shutil.rmtree(base, ignore_errors=True)
    base.mkdir(parents=True)
    respuesta = (pp["dir"] / "respuesta.txt").read_text(encoding="utf-8")
    mensajes = [{"role": "system", "content": X.SISTEMA["verilog"]},
                {"role": "user", "content": X.mensaje_inicial_orig(e)},
                {"role": "assistant", "content": respuesta}]
    ev = REPO / "evidencia" / f"{e['banco'].split('/')[-1]}.json"
    t_orig = sum(v.get("segundos", 5) for v in json.loads(ev.read_text())["simulacion"].values()) if ev.exists() else 60
    tiempo = int(max(240, 8 * t_orig))
    codigo = X.extrae(respuesta, "verilog")
    reg = {"id": e["id"], "modelo": m, "semilla": s, "condicion": condicion, "parte_de": pp["intento"], "intentos": []}
    for k in range(0, intentos + 1):
        if k > 0:
            r = X.pide(m, mensajes, s)
            codigo = X.extrae(r["texto"], "verilog")
            (base / f"respuesta-{k}.txt").write_text(r["texto"], encoding="utf-8")
        dir_k = base / f"intento-{k}"
        dir_c = REPO / ".construccion" / "ia18" / "repara" / condicion / m / e["id"] / f"s{s}-k{k}"
        shutil.rmtree(dir_c, ignore_errors=True)
        copia, cfg, _ = X.prepara(e, dir_k, codigo, "verilog")
        ok, errores, _ = X.compila(copia, cfg, dir_c / "compila")
        it = {"intento": k, "compila": ok, "segundos_generacion": r["segundos"] if k else 0}
        if not ok and X.MEMORIA_AGOTADA in errores:
            it["memoria_agotada"] = "compilar"
        mensaje_extra = ""
        if ok:
            it["sintetizable"], err_y = X.sintetizable(copia, cfg, dir_c / "compila")
            if err_y == X.MEMORIA_AGOTADA:
                it["memoria_agotada"] = "sintetizar"
            sim = X.simula(copia, dir_c, tiempo, vcd=True)
            if sim["memoria_agotada"]:
                it["memoria_agotada"] = "simular"
            it["pasa"] = X.pasa(sim) and it["sintetizable"]
            it["pruebas"] = [sum(v["pasan"] for v in sim.get("simulacion", {}).values()),
                             sum(v["pasan"] + v["fallan"] for v in sim.get("simulacion", {}).values())]
            if not X.pasa(sim):
                errores = X.extracto_sim(sim["log"]) or sim.get("error", "el banco falla sin mensaje")
                if not sim["tiempo_agotado"] and not sim["memoria_agotada"]:
                    it["vcd"] = X.diagnostico(e, cfg, dir_c, tiempo)
                    if condicion == "rico":
                        mensaje_extra = discrepancia(e, cfg, dir_c, tiempo)
            elif not it["sintetizable"]:
                errores = "El banco pasa, pero yosys no lo sintetiza:\n" + err_y
        else:
            it["pasa"] = False
            errores = X._rutas(errores)[-X.MAX_ERRORES:]
        it["mensaje_extra"] = mensaje_extra
        reg["intentos"].append(it)
        X.poda(dir_k, copia)
        shutil.rmtree(dir_c, ignore_errors=True)
        estado = ("PASA" if it["pasa"] else f"memoria agotada al {it['memoria_agotada']}"
                  if it.get("memoria_agotada") else "compila" if ok else "no compila")
        print(f"  repara-{condicion} {m} {e['id']} s{s} k{k}: {estado}", flush=True)
        if it["pasa"]:
            break
        if k < intentos:
            texto = ("El diseño no pasa. Esto dicen el compilador y el simulador:\n```\n" + (errores.strip() or
                     "(sin mensaje)") + "\n```\n")
            if mensaje_extra:
                texto += "\n" + mensaje_extra + "\n"
            texto += "Corrige el código y devuélvelo completo en un solo bloque."
            if k > 0:
                mensajes.append({"role": "assistant", "content": r["texto"]})
            mensajes.append({"role": "user", "content": texto})
    reg["fin"] = True
    (base / "registro.json").write_text(json.dumps(reg, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return reg


def corre_repara(condiciones) -> None:
    for pp in puntos_de_partida():
        for c in condiciones:
            reg = GEN18 / "repara" / c / pp["modelo"] / pp["id"] / f"semilla-{pp['semilla']}" / "registro.json"
            if reg.exists():
                continue
            try:
                repara(pp, c)
            except Exception as x:   # noqa: BLE001
                print(f"  repara-{c} {pp['modelo']} {pp['id']}: ERROR DEL EXPERIMENTO {type(x).__name__}: {x}",
                      flush=True)

# ---------------------------------------------------------------- resumen


def resumen() -> dict:
    tr = []
    for f in sorted((GEN18 / "traduce").glob("*/*/semilla-*/registro.json")):
        r = json.loads(f.read_text(encoding="utf-8"))
        if not r.get("fin"):
            continue
        its = r["intentos"]
        d, destino = r["id"].split(">")
        tr.append({"diseno": d, "destino": destino, "modelo": r["modelo"], "semilla": r["semilla"],
                   "intento_pasa": next((i["intento"] for i in its if i["pasa"]), None),
                   "compila": [i["compila"] for i in its], "tipos": [i["tipo_fallo"] for i in its],
                   "seg_gen": [i["segundos_generacion"] for i in its], "seg_banco": [i["segundos_banco"] for i in its],
                   "tokens": [i["tokens"] for i in its], "lineas": [i["lineas"] for i in its],
                   "pruebas": [[sum(v["pasan"] for k, v in i.get("simulacion", {}).items()
                                    if k.endswith("ghdl" if destino == "vhdl" else "icarus")),
                                sum(v["pasan"] + v["fallan"] for k, v in i.get("simulacion", {}).items()
                                    if k.endswith("ghdl" if destino == "vhdl" else "icarus"))] for i in its]})
    mu = [json.loads(f.read_text(encoding="utf-8")) for f in sorted((GEN18 / "mutantes").glob("*/resultado.json"))]
    for m in mu:
        for x in m["mutantes"]:
            x.pop("log", None)
    bi = [json.loads(f.read_text(encoding="utf-8")) for f in sorted((GEN18 / "banco-ia").glob("*/*/*/resultado.json"))]
    for b in bi:
        b["con_bueno"].pop("log", None)
    rp = [json.loads(f.read_text(encoding="utf-8")) for f in sorted((GEN18 / "repara").glob("*/*/*/*/registro.json"))]
    r = {"descripcion": "Capítulo 18: traducción Verilog↔VHDL con IA, mutantes del banco del libro y bancos de la IA",
         "modelos": X.MODELOS, "opciones": X.OPCIONES, "intentos_max": X.INTENTOS,
         "fecha": time.strftime("%Y-%m-%d %H:%M"), "traducciones": tr, "mutantes": mu, "bancos_ia": bi, "reparaciones": rp}
    EVID.write_text(json.dumps(r, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return r


def main(argv: list[str]) -> int:
    def opcion(nombre, defecto):
        return argv[argv.index(nombre) + 1].split(",") if nombre in argv else defecto
    modelos = opcion("--modelos", list(X.MODELOS))
    semillas = [int(s) for s in opcion("--semillas", ["1", "2", "3"])]
    if argv[:1] == ["traduce"]:
        traduce(opcion("--ids", TRADUCE), modelos, semillas)
    elif argv[:1] == ["mutantes"]:
        corre_mutantes()
    elif argv[:1] == ["repara"]:
        corre_repara(opcion("--condiciones", ["rico", "simple"]))
    elif argv[:1] == ["banco-ia"]:
        corre_banco_ia(modelos, semillas)
    r = resumen()
    print(f"{len(r['traducciones'])} traducciones, {len(r['mutantes'])} diseños con mutantes, "
          f"{len(r['bancos_ia'])} bancos de la IA")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
