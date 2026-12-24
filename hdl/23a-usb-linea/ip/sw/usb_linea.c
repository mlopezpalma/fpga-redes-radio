/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "usb_linea.h"

int usb_linea_comprueba(uintptr_t base)
{
    return USB_LINEA_REG(base, USB_LINEA_ID_OFS) == USB_LINEA_ID ? 0 : -1;
}

uint32_t usb_linea_ctrl_irq_en(uintptr_t base)
{
    return USB_LINEA_CAMPO(USB_LINEA_REG(base, USB_LINEA_CTRL_OFS), USB_LINEA_CTRL_IRQ_EN);
}

void usb_linea_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = USB_LINEA_REG(base, USB_LINEA_CTRL_OFS);   /* un w1c a 1 se borraría */
    USB_LINEA_REG(base, USB_LINEA_CTRL_OFS) = (r & ~USB_LINEA_CTRL_IRQ_EN_MSK) | USB_LINEA_PON(USB_LINEA_CTRL_IRQ_EN, v);
}

uint32_t usb_linea_estado_fin(uintptr_t base)
{
    return USB_LINEA_CAMPO(USB_LINEA_REG(base, USB_LINEA_ESTADO_OFS), USB_LINEA_ESTADO_FIN);
}

void usb_linea_borra_estado_fin(uintptr_t base)
{
    USB_LINEA_REG(base, USB_LINEA_ESTADO_OFS) = USB_LINEA_ESTADO_FIN_MSK;
}

uint32_t usb_linea_estado_err(uintptr_t base)
{
    return USB_LINEA_CAMPO(USB_LINEA_REG(base, USB_LINEA_ESTADO_OFS), USB_LINEA_ESTADO_ERR);
}

void usb_linea_borra_estado_err(uintptr_t base)
{
    USB_LINEA_REG(base, USB_LINEA_ESTADO_OFS) = USB_LINEA_ESTADO_ERR_MSK;
}

uint32_t usb_linea_estado_desb(uintptr_t base)
{
    return USB_LINEA_CAMPO(USB_LINEA_REG(base, USB_LINEA_ESTADO_OFS), USB_LINEA_ESTADO_DESB);
}

void usb_linea_borra_estado_desb(uintptr_t base)
{
    USB_LINEA_REG(base, USB_LINEA_ESTADO_OFS) = USB_LINEA_ESTADO_DESB_MSK;
}

uint32_t usb_linea_estado_activo(uintptr_t base)
{
    return USB_LINEA_CAMPO(USB_LINEA_REG(base, USB_LINEA_ESTADO_OFS), USB_LINEA_ESTADO_ACTIVO);
}

uint32_t usb_linea_estado_ocupacion(uintptr_t base)
{
    return USB_LINEA_CAMPO(USB_LINEA_REG(base, USB_LINEA_ESTADO_OFS), USB_LINEA_ESTADO_OCUPACION);
}
