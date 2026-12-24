"""Compila el programa de 19b: escribe rtl/firmware.hex y sw/programa.lst.

Busca un GCC para RISC-V de 32 bits: la variable RISCV_GCC, uno del PATH o el
de PlatformIO (~/.platformio/packages/toolchain-riscv32-esp, GCC 14 con la
biblioteca rv32im).
Uso: python sw/construir.py
"""
import os
import shutil
import subprocess
import sys
from pathlib import Path

AQUI = Path(__file__).resolve().parent
RAM_PALABRAS = 1024                                   # 4 KiB


def gcc():
    candidatos = [os.environ.get("RISCV_GCC", "")]
    candidatos += [shutil.which(n) or "" for n in
                   ("riscv64-unknown-elf-gcc", "riscv32-unknown-elf-gcc", "riscv32-esp-elf-gcc")]
    pio = ".platformio/packages/toolchain-riscv32-esp/bin/riscv32-esp-elf-gcc"
    candidatos += [str(Path.home() / pio)]
    for c in candidatos:
        if c and Path(c).exists():
            return c
    sys.exit("No hay GCC para RISC-V: define RISCV_GCC")


def main():
    cc = gcc()
    pre = cc[:-3]                                     # …-gcc → …-
    elf = AQUI / "programa.elf"
    subprocess.run([cc, "-march=rv32im", "-mabi=ilp32", "-O2", "-ffreestanding",
                    "-nostdlib", "-Wall", "-T", AQUI / "enlace.ld", AQUI / "inicio.S",
                    AQUI / "programa.c", "-o", elf], check=True)
    binario = AQUI / "programa.bin"
    subprocess.run([pre + "objcopy", "-O", "binary", elf, binario], check=True)
    datos = binario.read_bytes()
    assert len(datos) <= 0x800, f"el programa ocupa {len(datos)} bytes y pisa los datos"
    datos += bytes(-len(datos) % 4)
    palabras = [int.from_bytes(datos[i:i + 4], "little") for i in range(0, len(datos), 4)]
    palabras += [0] * (RAM_PALABRAS - len(palabras))
    (AQUI.parent / "rtl" / "firmware.hex").write_text("".join(f"{p:08x}\n" for p in palabras))
    lst = subprocess.run([pre + "objdump", "-d", "--no-show-raw-insn", elf],
                         capture_output=True, text=True, check=True).stdout
    # sin tabuladores ni la ruta absoluta del .elf: el listado se imprime en el libro
    lst = "\n".join(l.expandtabs(8).rstrip() for l in lst.splitlines()[3:])
    (AQUI / "programa.lst").write_text(lst.replace(str(AQUI) + "/", "") + "\n")
    print(f"{cc}\n{len(datos)} bytes de programa; firmware.hex de {RAM_PALABRAS} palabras")
    binario.unlink()
    elf.unlink()


if __name__ == "__main__":
    main()
