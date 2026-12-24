"""Nodo de ROS 2 (rclpy) que usa 41b en la KR260: recibe las dos imágenes, las pasa por el acelerador y publica
la disparidad. Sin probar en la placa (ver MEDIDAS.md). Necesita ROS 2 Humble y PYNQ en la misma Kria.

    ros2 run --prefix 'sudo -E' ... o, para probar:  sudo -E python3 nodo_estereo.py kr260.bit
"""
import sys

import numpy as np
import rclpy
from message_filters import ApproximateTimeSynchronizer, Subscriber
from pynq import Overlay, allocate
from rclpy.node import Node
from sensor_msgs.msg import Image


class Estereo(Node):
    def __init__(self, bit, ancho=640, alto=480):
        super().__init__("estereo_fpga")
        self.w, self.h = ancho, alto
        ol = Overlay(bit)
        self.dma = ol.dma
        self.ent = allocate(shape=(alto * ancho,), dtype=np.uint16)
        self.sal = allocate(shape=(alto * ancho,), dtype=np.uint16)
        izq = Subscriber(self, Image, "izq/image_rect")
        der = Subscriber(self, Image, "der/image_rect")
        ApproximateTimeSynchronizer([izq, der], 4, 0.005).registerCallback(self.par)
        self.pub = self.create_publisher(Image, "disparidad", 4)

    def par(self, mi, md):
        l = np.frombuffer(mi.data, np.uint8).astype(np.uint16)   # mono8, w × h
        r = np.frombuffer(md.data, np.uint8).astype(np.uint16)
        self.ent[:] = r << 8 | l
        self.dma.recvchannel.transfer(self.sal)
        self.dma.sendchannel.transfer(self.ent)
        self.dma.sendchannel.wait()
        self.dma.recvchannel.wait()
        out = Image(header=mi.header, height=self.h, width=self.w, encoding="mono8",
                    step=self.w)
        # d · 16, para que se vea en rqt_image_view
        out.data = ((self.sal & 0xF) * 16).astype(np.uint8).tobytes()
        self.pub.publish(out)


def main():
    rclpy.init()
    rclpy.spin(Estereo(sys.argv[1]))


if __name__ == "__main__":
    main()
