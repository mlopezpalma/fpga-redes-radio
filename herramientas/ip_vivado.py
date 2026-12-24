"""herramientas/ip_vivado.py: empaqueta la IP de un diseño con Vivado y la valida en un diseño de bloques de la KV260.

Uso (desde repo/, con ~/.venvs/fpga/bin/python):
  python herramientas/ip_vivado.py hdl/26a-fir [hdl/34a-uart ...]
Para cada diseño, en una sola sesión de Vivado 2024.2:
  1. regenera hdl/NNx/ip/ con herramientas/ip.py (lo que se empaqueta es lo que hay en el ip.yaml);
  2. ip/vivado/empaqueta.tcl: ipx::package_project del envoltorio <n>_axi en .construccion/ip/NNx/repo/;
  3. ip/vivado/kv260_bd.tcl: PS, SmartConnect, Processor System Reset y la IP; flujos y conduits a puertos
     externos; validate_bd_design. Sin bitstream;
  4. escribe evidencia/NNx-ip.json: VLNV, interfaces y pines que ve Vivado en la celda, dirección y rango
     asignados, si validó, avisos críticos y los segundos de cada fase; y, con herramientas/bd_exporta.tcl,
     evidencia/NNx-ip-bd.json (el diseño de bloques para bd_dibujo.py).
Vivado corre de uno en uno (flock en VIVADO_LOCK), con 8 GB de tope y sin swap, y espera a tener 20 GB libres.
"""
from __future__ import annotations

import json
import os
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ip as G  # noqa: E402

REPO = G.REPO

TCL = r"""
set_param general.maxThreads 4
set t0 [clock milliseconds]
set ip_dir {%(ip_dir)s}
set sal {%(sal)s}
set res {%(res)s}
set f [open $res w]
proc apunta {f k v} { puts $f "$k\t$v"; flush $f }
set ::argv [list $ip_dir]
%(empaqueta_bloque)s
apunta $f integridad [expr {[catch {ipx::check_integrity [ipx::current_core]} m] == 0}]
foreach b [ipx::get_bus_interfaces -of_objects [ipx::current_core]] {
    apunta $f ipx_interfaz "[get_property NAME $b]|[get_property ABSTRACTION_TYPE_VLNV $b]|[get_property INTERFACE_MODE $b]"
}
foreach p [ipx::get_user_parameters -of_objects [ipx::current_core]] {
    apunta $f ipx_parametro "[get_property NAME $p]|[get_property VALUE $p]"
}
catch {close_project}
set t1 [clock milliseconds]
apunta $f s_empaqueta [expr {($t1 - $t0) / 1000.0}]
if {[catch {source {%(bd)s}} msg]} { apunta $f error_bd $msg; close $f; exit 1 }
apunta $f validado $validado
set c [get_bd_cells %(celda)s]
apunta $f vlnv [get_property VLNV $c]
foreach i [get_bd_intf_pins -of_objects $c] {
    apunta $f interfaz "[get_property NAME $i]|[get_property VLNV $i]|[get_property MODE $i]|[get_property CONFIG.PROTOCOL $i]|[get_property CONFIG.FREQ_HZ $i]"
}
foreach p [get_bd_pins -of_objects $c] {
    if {[get_property INTF $p] ne "TRUE"} {
        apunta $f pin "[get_property NAME $p]|[get_property DIR $p]|[get_property TYPE $p]|[expr {[get_property LEFT $p] eq {} ? 1 : [get_property LEFT $p] - [get_property RIGHT $p] + 1}]"
    }
}
foreach s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data]] {
    apunta $f direccion "[get_property NAME $s]|[get_property OFFSET $s]|[get_property RANGE $s]"
}
foreach m [get_msg_config -count -severity {CRITICAL WARNING}] { apunta $f criticos $m }
set t2 [clock milliseconds]
apunta $f s_bd [expr {($t2 - $t1) / 1000.0}]
if {[file exists {%(exporta)s}]} {
    source {%(exporta)s}
    if {[catch {bd_exporta {%(bdjson)s} ip "%(nota)s"} msg]} { apunta $f error_exporta $msg }
}
apunta $f fin 1
close $f
"""


def construye(diseno: Path) -> dict:
    import yaml
    if (yaml.safe_load((Path(diseno) / "ip.yaml").read_text(encoding="utf-8")) or {}).get("compuesta"):
        return construye_compuesta(Path(diseno))
    d = G.escribe(diseno)
    base = G.CONSTRUCCION / d["carpeta"]
    ip_dir, sal = base / "repo", base / "bd"
    if d.get("hls"):   # la IP la empaqueta Vitis HLS (export_design): se usa tal cual
        ip_dir = base / "hls" / "prj" / "sol" / "impl" / "ip"
        if not (ip_dir / "component.xml").is_file():
            raise G.ErrorIP(f"falta la IP de Vitis HLS: herramientas/ip.py hdl/{d['carpeta']} --hls")
        bloque = (f"if {{[catch {{ipx::open_core {{{ip_dir / 'component.xml'}}}}} msg]}} "
                  "{ apunta $f error_empaqueta $msg; close $f; exit 1 }")
    else:
        bloque = (f"if {{[catch {{source {{{d['dir'] / 'ip' / 'vivado' / 'empaqueta.tcl'}}}}} msg]}} "
                  "{ apunta $f error_empaqueta $msg; close $f; exit 1 }")
    trabajo = base / "vivado"
    for x in (ip_dir, sal, trabajo):
        x.mkdir(parents=True, exist_ok=True)
    res = trabajo / "resultado.tsv"
    if res.exists():
        res.unlink()
    tcl = trabajo / "todo.tcl"
    tcl.write_text(TCL % {"ip_dir": ip_dir, "sal": sal, "res": res, "celda": f"{d['nombre']}_0",
                          "empaqueta_bloque": bloque,
                          "bd": d["dir"] / "ip" / "vivado" / "kv260_bd.tcl",
                          "exporta": REPO / "herramientas" / "bd_exporta.tcl",
                          "bdjson": G.EVIDENCIA / f"{d['carpeta']}-ip-bd.json",
                          "nota": f"la IP {d['nombre']}_axi de {d['carpeta']} sola en la KV260"}, encoding="utf-8")
    return _ejecuta_y_apunta(d, tcl, trabajo, res, d["vlnv"], G.EVIDENCIA / f"{d['carpeta']}-ip.json")


def _ejecuta_y_apunta(d, tcl, trabajo, res, vlnv, salida, extra=None):
    t0 = time.time()
    p = G.vivado(["-source", tcl], trabajo, 4 * 3600)
    total = round(time.time() - t0, 1)
    ev = {"diseno": d["carpeta"], "fecha": time.time(), "vivado": "2024.2", "parte": "xck26-sfvc784-2LV-c",
          "placa": "xilinx.com:kv260_som:part0:1.4", "vlnv_esperada": d["vlnv"], "interfaces": [], "pines": [],
          "ipx_interfaces": [], "ipx_parametros": {}, "direcciones": [], "segundos_con_espera": total}
    for ln in (res.read_text(encoding="utf-8").splitlines() if res.exists() else []):
        k, _, v = ln.partition("\t")
        if k == "interfaz":
            n, vl, modo, prot, fq = (v.split("|") + [""] * 5)[:5]
            ev["interfaces"].append({"nombre": n, "vlnv": vl, "modo": modo, "protocolo": prot, "freq_hz": fq})
        elif k == "pin":
            n, di, tipo, w = v.split("|")
            ev["pines"].append({"nombre": n, "dir": di, "tipo": tipo, "ancho": int(w)})
        elif k == "ipx_interfaz":
            n, vl, modo = v.split("|")
            ev["ipx_interfaces"].append({"nombre": n, "vlnv": vl, "modo": modo})
        elif k == "ipx_parametro":
            n, val = v.split("|", 1)
            ev["ipx_parametros"][n] = val
        elif k == "direccion":
            n, off, rg = v.split("|")
            ev["direcciones"].append({"segmento": n, "desplazamiento": off, "rango": rg})
        elif k in ("validado", "integridad", "fin"):
            ev[k] = v == "1"
        elif k in ("s_empaqueta", "s_bd"):
            ev[k] = float(v)
        elif k == "criticos":
            ev["avisos_criticos"] = int(v)
        else:
            ev[k] = v
    propio = [a for a in ev["direcciones"] if d["nombre"] in a["segmento"]]
    if propio:
        ev["direccion"], ev["rango"] = propio[0]["desplazamiento"], propio[0]["rango"]
    ev["validado"] = bool(ev.get("validado")) and ev.get("vlnv") == d["vlnv"]
    if p.memoria_agotada:
        ev["estado"] = "memoria"
        ev["error"] = "memoria agotada al empaquetar o validar (tope de 8 GB)"
    elif not ev.get("fin"):
        ev.setdefault("error", (p.stdout + p.stderr)[-1500:])
    ev["segundos_vivado"] = round(ev.get("s_empaqueta", 0) + ev.get("s_bd", 0), 1)
    ev.update(extra or {})
    salida.write_text(json.dumps(ev, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    return ev


# ---------------------------------------------------------------- IP compuesta (jerarquía)
def frecuencia_kv260(mhz):
    """La frecuencia que da de verdad un pl_clk del PS de la KV260 (IOPLL de 999,99001 MHz entre un entero): la
    IP compuesta la lleva fija al empaquetarse y tiene que coincidir. mhz = 1000/n."""
    return round(999_990_010 / round(1000 / mhz))


def _reloj_de(relojes, interfaz):
    return next((r["nombre"] for r in relojes if interfaz in (r.get("interfaces") or [])), None)


def construye_compuesta(diseno: Path) -> dict:
    """compuesta: un diseño de bloques con las IP de otros diseños (cada una con su ip.yaml, su banco y su
    empaquetado), sus flujos unidos y un SmartConnect que reparte s_axi; se valida, se exporta (lo de dentro, para
    bd_dibujo.py), se empaqueta como una sola IP (ipx::package_project -module) y esa IP se valida en la KV260."""
    import yaml
    diseno = diseno.resolve()
    y = yaml.safe_load((diseno / "ip.yaml").read_text(encoding="utf-8"))
    c = y["compuesta"]
    n = y["nombre"]
    clave = G.clave_de(diseno)
    vlnv = f"{G.VENDOR}:{G.LIBRERIA}:{n}_axi:{y.get('version', '1.0')}"
    subs, catalogo, repos_ext = [], [], []
    for cel in c["celdas"]:
        if cel.get("vlnv"):   # una IP del catálogo de Vivado o de un fabricante (la DPU de 58b, un FIFO…)
            if cel.get("repositorio"):   # «$VARIABLE» o una ruta: la IP con licencia no va al repositorio
                r = cel["repositorio"]
                r = os.environ.get(r[1:], "") if r.startswith("$") else r
                if not r:
                    raise G.ErrorIP(f"{cel['nombre']}: falta la ruta de su IP ({cel['repositorio']})")
                repos_ext += r.split(":")
            catalogo.append(cel)
            continue
        dsub = G.escribe(REPO / "hdl" / cel["diseno"]) if not Path(cel["diseno"]).is_absolute() else G.escribe(Path(cel["diseno"]))
        if dsub["relojes"] or dsub.get("hls"):
            raise G.ErrorIP(f"{cel['nombre']}: en una compuesta, de momento, solo IP del libro generadas y de un reloj")
        subs.append((cel["nombre"], dsub))
    con = [tuple(x) for x in c.get("conexiones") or []]
    usados = {a for a, b in con} | {b for a, b in con}
    base = G.CONSTRUCCION / diseno.name
    trabajo, comp_ip, sal = base / "vivado", base / "repo", base / "bd"
    for x in (trabajo, comp_ip, sal):
        x.mkdir(parents=True, exist_ok=True)
    res = trabajo / "resultado.tsv"
    if res.exists():
        res.unlink()
    L = ["set_param general.maxThreads 4", "set t0 [clock milliseconds]", f"set res {{{res}}}",
         "set f [open $res w]", 'proc apunta {f k v} { puts $f "$k\t$v"; flush $f }']
    repos = []
    for nombre, dsub in subs:   # 1) cada IP, en su repositorio
        r = G.CONSTRUCCION / dsub["carpeta"] / "repo"
        r.mkdir(parents=True, exist_ok=True)
        repos.append(str(r))
        L += [f"set ::argv [list {{{r}}}]",
              f"if {{[catch {{source {{{dsub['dir'] / 'ip' / 'vivado' / 'empaqueta.tcl'}}}}} msg]}} "
              f"{{ apunta $f error_empaqueta \"{nombre}: $msg\"; close $f; exit 1 }}",
              "catch {close_project}"]
    ext_flujos, ext_irq, ext_cond = [], [], []
    L += ["# 2) el diseño de bloques de la IP compuesta",
          f"create_project comp {{{sal / 'comp'}}} -part xck26-sfvc784-2LV-c -force",
          f"set_property ip_repo_paths [list {' '.join('{' + r + '}' for r in repos + repos_ext)}] [current_project]",
          "update_ip_catalog", f"create_bd_design {n}"]

    def crea_catalogo():
        out = []
        for cel in catalogo:
            out.append(f"set cc [create_bd_cell -type ip -vlnv {cel['vlnv']} {cel['nombre']}]")
            if cel.get("config"):
                out.append("set_property -dict [list " + " ".join(f"CONFIG.{k} {{{v}}}" for k, v in cel["config"].items())
                           + "] $cc")
        return out
    if not subs:   # solo celdas de catálogo (58b: la DPU): s_axi, aclk y aresetn son pines de una de ellas
        if not all(c.get(k) for k in ("s_axi", "aclk", "aresetn")):
            raise G.ErrorIP("compuesta sin IP del libro: di qué pines son s_axi, aclk y aresetn (celda/pin)")
        L += crea_catalogo() + [
            f"make_bd_intf_pins_external -name s_axi [get_bd_intf_pins {c['s_axi']}]",
            f"make_bd_pins_external -name aclk [get_bd_pins {c['aclk']}]",
            f"make_bd_pins_external -name aresetn [get_bd_pins {c['aresetn']}]",
            "set aclk [get_bd_ports aclk]", "set aresetn [get_bd_ports aresetn]", "set s [get_bd_intf_ports s_axi]",
            "set_property CONFIG.FREQ_HZ 99999001 $aclk", "set_property CONFIG.FREQ_HZ 99999001 $s"]
        catalogo_hecho = True
    else:
        catalogo_hecho = False
        L += [
          # la frecuencia, la de pl_clk0 en la KV260 (99,999 MHz): si no coincide, la automatización mete un
          # Clocking Wizard al ponerla en el diseño de prueba
          "set aclk [create_bd_port -dir I -type clk -freq_hz 99999001 aclk]",
          "set aresetn [create_bd_port -dir I -type rst aresetn]",
          "set_property CONFIG.POLARITY ACTIVE_LOW $aresetn",
          "set s [create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 s_axi]",
          "set_property -dict [list CONFIG.PROTOCOL AXI4LITE CONFIG.DATA_WIDTH 32 CONFIG.ADDR_WIDTH 16 "
          "CONFIG.FREQ_HZ 99999001] $s",
          "set sc [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect ctrl]",
          f"set_property -dict [list CONFIG.NUM_SI {{1}} CONFIG.NUM_MI {{{len(subs)}}}] $sc",
          "connect_bd_intf_net $s [get_bd_intf_pins ctrl/S00_AXI]",
          "connect_bd_net $aclk [get_bd_pins ctrl/aclk]", "connect_bd_net $aresetn [get_bd_pins ctrl/aresetn]"]
    en_otro = {p_ for r in c.get("relojes") or [] for p_ in (r.get("pines") or []) + (r.get("reset") or [])}
    otros_sc = [r for r in c.get("relojes") or [] if any(f"{nm}/aclk" in (r.get("pines") or []) for nm, _ in subs)]
    if otros_sc:   # una IP del libro en otro reloj: el SmartConnect cruza el dominio
        L.append(f"set_property CONFIG.NUM_CLKS {{{1 + len(otros_sc)}}} $sc")
    for k, (nombre, dsub) in enumerate(subs):
        L += [f"create_bd_cell -type ip -vlnv {dsub['vlnv']} {nombre}",
              f"connect_bd_intf_net [get_bd_intf_pins ctrl/M{k:02d}_AXI] [get_bd_intf_pins {nombre}/s_axi]"]
        L += [f"connect_bd_net $aclk [get_bd_pins {nombre}/aclk]"] if f"{nombre}/aclk" not in en_otro else []
        L += [f"connect_bd_net $aresetn [get_bd_pins {nombre}/aresetn]"] if f"{nombre}/aresetn" not in en_otro else []
    if not catalogo_hecho:
        L += crea_catalogo()
    relojes_c = []
    for r in c.get("relojes") or []:   # relojes de la compuesta además de aclk, cada uno a sus pines
        relojes_c.append(r)
        L += [f"set pr [create_bd_port -dir I -type clk -freq_hz {r.get('hz') or frecuencia_kv260(r['mhz'])} {r['nombre']}]"]
        for pin in r.get("pines") or []:
            L.append(f"connect_bd_net $pr [get_bd_pins {pin}]")
        if r in otros_sc:
            L.append(f"connect_bd_net $pr [get_bd_pins ctrl/aclk{otros_sc.index(r) + 1}]")
        if r.get("interfaces"):
            L.append(f"set_property CONFIG.ASSOCIATED_BUSIF {{{':'.join(r['interfaces'])}}} $pr")
        if r.get("reset"):
            L += [f"set prr [create_bd_port -dir I -type rst {r['nombre']}_aresetn]",
                  "set_property CONFIG.POLARITY ACTIVE_LOW $prr",
                  f"set_property CONFIG.ASSOCIATED_RESET {{{r['nombre']}_aresetn}} $pr"]
            for pin in r["reset"]:
                L.append(f"connect_bd_net $prr [get_bd_pins {pin}]")
    for a, b in con:
        if "/" in a and "/" in b and not a.startswith("reloj:"):
            L.append(f"connect_bd_intf_net [get_bd_intf_pins {a}] [get_bd_intf_pins {b}]")
    for cel in catalogo:   # lo que queda suelto de una celda de catálogo: relojes a aclk, resets bajos a aresetn,
        nm = cel["nombre"]  # interfaces a puertos externos con su nombre
        L += [f"foreach p [get_bd_pins -of_objects [get_bd_cells {nm}] -filter {{TYPE == clk && DIR == I}}] {{",
              "    if {[llength [get_bd_nets -quiet -of_objects $p]] == 0} { connect_bd_net $aclk $p }", "}",
              f"foreach p [get_bd_pins -of_objects [get_bd_cells {nm}] -filter {{TYPE == rst && DIR == I}}] {{",
              "    if {[llength [get_bd_nets -quiet -of_objects $p]] == 0 && [get_property CONFIG.POLARITY $p] ne \"ACTIVE_HIGH\"} "
              "{ connect_bd_net $aresetn $p }", "}",
              f"foreach p [get_bd_intf_pins -of_objects [get_bd_cells {nm}]] {{",
              "    if {[llength [get_bd_intf_nets -quiet -of_objects $p]] == 0} { "
              f"make_bd_intf_pins_external -name {nm}_[get_property NAME $p] $p }}", "}"]
        for pin in cel.get("interrupciones") or []:
            ext_irq.append(f"{nm}/{pin}")
    for nombre, dsub in subs:
        for f in dsub["entradas"] + dsub["salidas"]:
            pin = ("s" if f in dsub["entradas"] else "m") + f"_axis_{f['nombre']}"
            if f"{nombre}/{pin}" in usados:
                continue
            ext = f"{nombre}_{f['nombre']}"
            ext_flujos.append((ext, f, f in dsub["entradas"]))
            L.append(f"make_bd_intf_pins_external -name {('s' if f in dsub['entradas'] else 'm')}_axis_{ext} "
                     f"[get_bd_intf_pins {nombre}/{pin}]")
        for i in dsub["irqs"]:
            ext_irq.append(f"{nombre}/{i['nombre']}")
        for cd in dsub["conduits"]:
            ext_cond.append((f"{nombre}_{cd['nombre']}", cd))
            L.append(f"make_bd_pins_external -name {nombre}_{cd['nombre']} [get_bd_pins {nombre}/{cd['nombre']}]")
    otros = {i for r in relojes_c for i in r.get("interfaces") or []}
    busif = ":".join(["s_axi"] + [b for b in [("s" if e else "m") + f"_axis_{x}" for x, _, e in ext_flujos]
                                  if b not in otros])
    L.append(f"set_property CONFIG.ASSOCIATED_BUSIF {{{busif}}} $aclk")
    L.append("set_property CONFIG.ASSOCIATED_RESET {aresetn} $aclk")
    if ext_irq:
        L += [f"set cc [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat irq_concat]",
              f"set_property CONFIG.NUM_PORTS {len(ext_irq)} $cc"]
        for k, i in enumerate(ext_irq):
            L.append(f"connect_bd_net [get_bd_pins {i}] [get_bd_pins irq_concat/In{k}]")
        L += ["set pi [create_bd_port -dir O -type intr -from " + f"{len(ext_irq) - 1} -to 0 irq]",
              "connect_bd_net [get_bd_pins irq_concat/dout] $pi"]
    ventana = max([0x1000] + [1 << dsub["aw"] for _, dsub in subs])
    if not subs:
        L += ["assign_bd_address",
              "# un maestro que sale de la IP (la DPU a la DDR) ve todo su espacio, no la ventana de 64 KiB por defecto",
              "foreach e [get_bd_addr_spaces -of_objects [get_bd_cells]] {",
              "    foreach sg [get_bd_addr_segs -quiet -of_objects $e] {",
              "        if {[llength [get_bd_intf_ports -quiet -of_objects [get_bd_addr_segs -quiet -of_objects $sg]]] > 0 ||",
              "            [string match *M_AXI* [get_property NAME $sg]]} {",
              "            catch {set_property offset 0x0 $sg}",
              "            catch {set_property range [get_property RANGE $e] $sg}",
              "        }", "    }", "}"]
    for k, (nombre, dsub) in enumerate(subs):   # una ventana de 4 KiB por IP, en el orden de «celdas»
        L.append(f"assign_bd_address -offset 0x{k * ventana:X} -range {ventana // 1024}K -target_address_space "
                 f"[get_bd_addr_spaces s_axi] [lindex [get_bd_addr_segs {nombre}/s_axi/*] end]")
    L += ["set ok [expr {[catch {validate_bd_design} msg] == 0}]", "apunta $f validado_dentro $ok",
          "save_bd_design",
          f"if {{[file exists {{{REPO / 'herramientas' / 'bd_exporta.tcl'}}}]}} {{",
          f"    source {{{REPO / 'herramientas' / 'bd_exporta.tcl'}}}",
          f"    if {{[catch {{bd_exporta {{{G.EVIDENCIA / (diseno.name + '-ip-dentro.json')}}} dentro "
          f"\"lo de dentro de {n}_axi\"}} msg]}} {{ apunta $f error_exporta $msg }}", "}",
          "foreach sg [get_bd_addr_segs -of_objects [get_bd_addr_spaces s_axi]] {",
          '    apunta $f dentro "[get_property NAME $sg]|[get_property OFFSET $sg]|[get_property RANGE $sg]"', "}",
          "# 3) el diseño de bloques, empaquetado como una sola IP",
          f"if {{[catch {{ipx::package_project -root_dir {{{comp_ip}}} -vendor {G.VENDOR} -library {G.LIBRERIA} "
          f"-taxonomy /UserIP -module {n} -import_files -force}} msg]}} {{ apunta $f error_empaqueta $msg; close $f; exit 1 }}",
          "set nucleo [ipx::current_core]", f"set_property name {n}_axi $nucleo",
          f"set_property version {y.get('version', '1.0')} $nucleo",
          f'set_property display_name {G._tcl(y["titulo"] + " (libro, " + clave + ", compuesta)")} $nucleo',
          "ipx::create_xgui_files $nucleo", "ipx::update_checksums $nucleo",
          "apunta $f integridad [expr {[catch {ipx::check_integrity $nucleo} m] == 0}]",
          "foreach b [ipx::get_bus_interfaces -of_objects $nucleo] {",
          '    apunta $f ipx_interfaz "[get_property NAME $b]|[get_property ABSTRACTION_TYPE_VLNV $b]|[get_property INTERFACE_MODE $b]"',
          "}", "ipx::save_core $nucleo", "catch {close_project}",
          "set t1 [clock milliseconds]", "apunta $f s_empaqueta [expr {($t1 - $t0) / 1000.0}]"]
    # 4) la IP compuesta sola en la KV260, con el mismo Tcl que una IP generada
    dc = {"nombre": n, "carpeta": diseno.name, "irqs": [{"nombre": "irq"}] if ext_irq else [],
          "relojes": [{"nombre": r["nombre"], "mhz": r["mhz"], "puerto": r["nombre"], "reset": r.get("reset"),
                       "fuente": r.get("fuente", "ps"), "interfaces": r.get("interfaces")} for r in relojes_c],
          "maestros_ps": c.get("maestros_ps") or {},
          "conduits": [{"nombre": x} for x, _ in ext_cond], "vlnv": vlnv,
          "entradas": [dict(f, nombre=x, reloj=_reloj_de(relojes_c, "s_axis_" + x)) for x, f, e in ext_flujos if e],
          "salidas": [dict(f, nombre=x, reloj=_reloj_de(relojes_c, "m_axis_" + x)) for x, f, e in ext_flujos if not e]}
    dc["hls_nombres"] = {"vlnv": vlnv, "s_axi": "s_axi", "aclk": "aclk", "aresetn": "aresetn",
                         "flujo": {f["nombre"]: ("s" if f in dc["entradas"] else "m") + f"_axis_{f['nombre']}"
                                   for f in dc["entradas"] + dc["salidas"]},
                         "irq": {"irq": "irq"}, "conduit": {x: x for x, _ in ext_cond},
                         "relojes": {r["nombre"]: (r["nombre"], f"{r['nombre']}_aresetn") for r in relojes_c}}
    bd = G.tcl_bd(dc).replace("set_param general.maxThreads 4\n", "")
    L += [f"set ip_dir {{{comp_ip}}}", f"set sal {{{sal}}}", bd,
          "apunta $f validado $validado", f"set c [get_bd_cells {n}_0]", "apunta $f vlnv [get_property VLNV $c]",
          "foreach i [get_bd_intf_pins -of_objects $c] {",
          '    apunta $f interfaz "[get_property NAME $i]|[get_property VLNV $i]|[get_property MODE $i]|'
          '[get_property CONFIG.PROTOCOL $i]|[get_property CONFIG.FREQ_HZ $i]"', "}",
          "foreach p [get_bd_pins -of_objects $c] {",
          '    if {[get_property INTF $p] ne "TRUE"} {',
          '        apunta $f pin "[get_property NAME $p]|[get_property DIR $p]|[get_property TYPE $p]|'
          '[expr {[get_property LEFT $p] eq {} ? 1 : [get_property LEFT $p] - [get_property RIGHT $p] + 1}]"', "    }", "}",
          "foreach s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data]] {",
          '    apunta $f direccion "[get_property NAME $s]|[get_property OFFSET $s]|[get_property RANGE $s]"', "}",
          "set t2 [clock milliseconds]", "apunta $f s_bd [expr {($t2 - $t1) / 1000.0}]",
          f"source {{{REPO / 'herramientas' / 'bd_exporta.tcl'}}}",
          f"catch {{bd_exporta {{{G.EVIDENCIA / (diseno.name + '-ip-bd.json')}}} ip \"{n}_axi en la KV260\"}}",
          "apunta $f fin 1", "close $f"]
    tcl = trabajo / "todo.tcl"
    tcl.write_text("\n".join(L) + "\n", encoding="utf-8")
    dd = {"carpeta": diseno.name, "nombre": n, "vlnv": vlnv}
    ev = _ejecuta_y_apunta(dd, tcl, trabajo, res, vlnv, G.EVIDENCIA / f"{diseno.name}-ip.json",
                           {"compuesta": [{"celda": nm, "diseno": ds["carpeta"], "vlnv": ds["vlnv"]} for nm, ds in subs]
                            + [{"celda": cel["nombre"], "diseno": None, "vlnv": cel["vlnv"]} for cel in catalogo],
                            "conexiones": [list(x) for x in con]})
    dentro = [l.split("\t", 1)[1].split("|") for l in res.read_text(encoding="utf-8").splitlines()
              if l.startswith("dentro\t")] if res.exists() else []
    ev["mapa_dentro"] = [{"segmento": a, "desplazamiento": b, "rango": c_} for a, b, c_ in dentro]
    ev["validado"] = bool(ev.get("validado")) and ev.get("validado_dentro") == "1"
    (G.EVIDENCIA / f"{diseno.name}-ip.json").write_text(json.dumps(ev, ensure_ascii=False, indent=1) + "\n",
                                                       encoding="utf-8")
    return ev


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    malos = 0
    for a in argv:
        ev = construye(REPO / a)
        print(f"{ev['diseno']}: {'valida' if ev['validado'] else 'NO valida'}; {ev.get('vlnv')}; "
              f"{ev.get('direccion')} + {ev.get('rango')}; Vivado {ev.get('s_empaqueta')} s + {ev.get('s_bd')} s"
              + (f"; ERROR {ev['error'][-400:]}" if ev.get("error") else ""), flush=True)
        malos += not ev["validado"]
    return 1 if malos else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
