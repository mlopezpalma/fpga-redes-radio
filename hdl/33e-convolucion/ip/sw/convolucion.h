/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 33e-convolucion: Convolución 3 × 3 programable. Igual en cualquier procesador: solo cambia la base. */
#ifndef CONVOLUCION_H
#define CONVOLUCION_H
#include <stdint.h>

#define CONVOLUCION_TAMANO 0x20u
#define CONVOLUCION_ID 0x33E00100u

/* ID: Identificador: 33E, versión 1.0 */
#define CONVOLUCION_ID_OFS 0x00u
#define CONVOLUCION_ID_RESET 0x33E00100u

/* ANCHO: Píxeles por línea (ANCHO) */
#define CONVOLUCION_ANCHO_OFS 0x04u
#define CONVOLUCION_ANCHO_RESET 0x00000280u
#define CONVOLUCION_ANCHO_VALOR_POS 0u
#define CONVOLUCION_ANCHO_VALOR_MSK 0x00000FFFu

/* FILA0: Pesos de la línea más antigua de la ventana, enteros con signo de 8 bits */
#define CONVOLUCION_FILA0_OFS 0x08u
#define CONVOLUCION_FILA0_K0_POS 0u
#define CONVOLUCION_FILA0_K0_MSK 0x000000FFu
#define CONVOLUCION_FILA0_K1_POS 8u
#define CONVOLUCION_FILA0_K1_MSK 0x0000FF00u
#define CONVOLUCION_FILA0_K2_POS 16u
#define CONVOLUCION_FILA0_K2_MSK 0x00FF0000u

/* FILA1: Pesos de la línea central */
#define CONVOLUCION_FILA1_OFS 0x0Cu
#define CONVOLUCION_FILA1_RESET 0x00000100u
#define CONVOLUCION_FILA1_K3_POS 0u
#define CONVOLUCION_FILA1_K3_MSK 0x000000FFu
#define CONVOLUCION_FILA1_K4_POS 8u
#define CONVOLUCION_FILA1_K4_MSK 0x0000FF00u
#define CONVOLUCION_FILA1_K5_POS 16u
#define CONVOLUCION_FILA1_K5_MSK 0x00FF0000u

/* FILA2: Pesos de la línea más reciente */
#define CONVOLUCION_FILA2_OFS 0x10u
#define CONVOLUCION_FILA2_K6_POS 0u
#define CONVOLUCION_FILA2_K6_MSK 0x000000FFu
#define CONVOLUCION_FILA2_K7_POS 8u
#define CONVOLUCION_FILA2_K7_MSK 0x0000FF00u
#define CONVOLUCION_FILA2_K8_POS 16u
#define CONVOLUCION_FILA2_K8_MSK 0x00FF0000u

/* ESCALA: Escala de la suma */
#define CONVOLUCION_ESCALA_OFS 0x14u
#define CONVOLUCION_ESCALA_DESP_POS 0u
#define CONVOLUCION_ESCALA_DESP_MSK 0x0000000Fu
#define CONVOLUCION_ESCALA_SESGO_POS 8u
#define CONVOLUCION_ESCALA_SESGO_MSK 0x0000FF00u

/* ESTADO: Estado del flujo de salida */
#define CONVOLUCION_ESTADO_OFS 0x18u
#define CONVOLUCION_ESTADO_OCUPACION_POS 0u
#define CONVOLUCION_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define CONVOLUCION_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CONVOLUCION_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CONVOLUCION_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un convolucion de esta versión; -1 si no */
int convolucion_comprueba(uintptr_t base);
uint32_t convolucion_ancho_valor(uintptr_t base);
uint32_t convolucion_fila0_k0(uintptr_t base);
void convolucion_pon_fila0_k0(uintptr_t base, uint32_t v);
uint32_t convolucion_fila0_k1(uintptr_t base);
void convolucion_pon_fila0_k1(uintptr_t base, uint32_t v);
uint32_t convolucion_fila0_k2(uintptr_t base);
void convolucion_pon_fila0_k2(uintptr_t base, uint32_t v);
uint32_t convolucion_fila1_k3(uintptr_t base);
void convolucion_pon_fila1_k3(uintptr_t base, uint32_t v);
uint32_t convolucion_fila1_k4(uintptr_t base);
void convolucion_pon_fila1_k4(uintptr_t base, uint32_t v);
uint32_t convolucion_fila1_k5(uintptr_t base);
void convolucion_pon_fila1_k5(uintptr_t base, uint32_t v);
uint32_t convolucion_fila2_k6(uintptr_t base);
void convolucion_pon_fila2_k6(uintptr_t base, uint32_t v);
uint32_t convolucion_fila2_k7(uintptr_t base);
void convolucion_pon_fila2_k7(uintptr_t base, uint32_t v);
uint32_t convolucion_fila2_k8(uintptr_t base);
void convolucion_pon_fila2_k8(uintptr_t base, uint32_t v);
uint32_t convolucion_escala_desp(uintptr_t base);
void convolucion_pon_escala_desp(uintptr_t base, uint32_t v);
uint32_t convolucion_escala_sesgo(uintptr_t base);
void convolucion_pon_escala_sesgo(uintptr_t base, uint32_t v);
uint32_t convolucion_estado_ocupacion(uintptr_t base);

#endif
