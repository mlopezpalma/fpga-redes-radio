"""Recibe en el PC las tramas de 35b-rgmii-tx (Colorlight i5) y comprueba
que no falta ninguna muestra. La tarjeta del PC debe tener 192.168.10.1/24,
con el cable directo a la toma del PHY 0. Uso: python recibe.py [segundos]
"""
import socket
import struct
import sys
import time

PUERTO, MUESTRAS = 30001, 512

s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 1 << 22)
s.bind(("0.0.0.0", PUERTO))
duracion = float(sys.argv[1]) if len(sys.argv) > 1 else 10.0
tramas = perdidas = 0
esperada = None
t0 = time.time()
while time.time() - t0 < duracion:
    datos, origen = s.recvfrom(2048)
    m = struct.unpack(f">{MUESTRAS}H", datos)
    if any((m[k + 1] - m[k]) & 0xFFFF != 1 for k in range(MUESTRAS - 1)):
        print("muestras no consecutivas dentro de una trama")
    if esperada is not None and m[0] != esperada:
        perdidas += ((m[0] - esperada) & 0xFFFF) // MUESTRAS
    esperada = (m[-1] + 1) & 0xFFFF
    tramas += 1
dt = time.time() - t0
print(f"{tramas} tramas de {origen[0]} en {dt:.1f} s: {tramas / dt:.0f} tramas/s, "
      f"{tramas * MUESTRAS / dt / 1e3:.0f} k muestras/s, {perdidas} perdidas")
