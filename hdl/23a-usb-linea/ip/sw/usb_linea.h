/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 23a-usb-linea: Línea USB de velocidad completa. Igual en cualquier procesador: solo cambia la base. */
#ifndef USB_LINEA_H
#define USB_LINEA_H
#include <stdint.h>

#define USB_LINEA_TAMANO 0x10u
#define USB_LINEA_ID 0x23A00100u

/* ID: Identificador: 23A, versión 1.0 */
#define USB_LINEA_ID_OFS 0x00u
#define USB_LINEA_ID_RESET 0x23A00100u

/* CTRL: Control */
#define USB_LINEA_CTRL_OFS 0x04u
#define USB_LINEA_CTRL_IRQ_EN_POS 0u
#define USB_LINEA_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define USB_LINEA_ESTADO_OFS 0x08u
#define USB_LINEA_ESTADO_FIN_POS 0u
#define USB_LINEA_ESTADO_FIN_MSK 0x00000001u
#define USB_LINEA_ESTADO_ERR_POS 1u
#define USB_LINEA_ESTADO_ERR_MSK 0x00000002u
#define USB_LINEA_ESTADO_DESB_POS 2u
#define USB_LINEA_ESTADO_DESB_MSK 0x00000004u
#define USB_LINEA_ESTADO_ACTIVO_POS 3u
#define USB_LINEA_ESTADO_ACTIVO_MSK 0x00000008u
#define USB_LINEA_ESTADO_OCUPACION_POS 8u
#define USB_LINEA_ESTADO_OCUPACION_MSK 0x00007F00u

/* acceso: base es la dirección del periférico para el procesador */
#define USB_LINEA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define USB_LINEA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define USB_LINEA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un usb_linea de esta versión; -1 si no */
int usb_linea_comprueba(uintptr_t base);
uint32_t usb_linea_ctrl_irq_en(uintptr_t base);
void usb_linea_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t usb_linea_estado_fin(uintptr_t base);
void usb_linea_borra_estado_fin(uintptr_t base);
uint32_t usb_linea_estado_err(uintptr_t base);
void usb_linea_borra_estado_err(uintptr_t base);
uint32_t usb_linea_estado_desb(uintptr_t base);
void usb_linea_borra_estado_desb(uintptr_t base);
uint32_t usb_linea_estado_activo(uintptr_t base);
uint32_t usb_linea_estado_ocupacion(uintptr_t base);

#endif
