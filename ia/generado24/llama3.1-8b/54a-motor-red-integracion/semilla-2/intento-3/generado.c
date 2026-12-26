#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <linux/uio.h>
#include <sys/mman.h>

#define MOTOR_TAMANO 0x20u
#define MOTOR_ID 0x54A00100u

// Funciones de motor
int motor_comprueba(uintptr_t base) {
    return (MOTOR_ID == * (volatile uint32_t *)((uintptr_t)(base) + MOTOR_ID_OFS));
}

void motor_pon_cfg_dir_valor(uintptr_t base, uint32_t v) {
    MOTOR_REG(base, MOTOR_CFG_DIR_OFS) = (v << MOTOR_CFG_DIR_VALOR_POS) & MOTOR_CFG_DIR_VALOR_MSK;
}

uint32_t motor_cfg_dato_valor(uintptr_t base) {
    return MOTOR_CAMPO(MOTOR_REG(base, MOTOR_CFG_DATO_OFS), CFG_DATO);
}

void motor_pon_ctrl_we(uintptr_t base) {
    MOTOR_PON(CTRL.WE_POS, 1);
}

int motor_carga(uintptr_t base, const uint16_t *dir, const uint32_t *dato, int n) {
    if (!motor_comprueba(base)) {
        return -1;
    }
    for (int i = 0; i < n; ++i) {
        motor_pon_cfg_dir_valor(base, dir[i]);
        motor_pon_cfg_dato_valor(base, dato[i]);
        motor_pon_ctrl_we(base);
    }
    return n;
}

void motor_borra_estado_desb(uintptr_t base) {
    MOTOR_REG(base, MOTOR_ESTADO_OFS) &= ~MOTOR_ESTADO_DESB_MSK;
}

int motor_espera(uintptr_t base) {
    if (motor_estado_desb(base)) {
        motor_borra_estado_desb(base);
        return -1;
    }
    while (motor_estado_res(base) != RES) {}
    motor_borra_estado_desb(base);
    return 0;
}

// Definir las constantes de desplazamiento y máscara
#define MOTOR_ID_OFS 0x00u
#define MOTOR_CFG_DIR_OFS 0x04u
#define MOTOR_CFG_DATO_OFS 0x08u
#define CTRL_OFS 0x0Cu
#define MOTOR_ESTADO_OFS 0x10u

// Definir las constantes de estado
#define RES 1
#define CFG_DIR 11
#define CFG_DATO 12

// Definir las macros para acceso a registros y campos
#define MOTOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MOTOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MOTOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

// Definir las constantes de mapa
#define MAP_SHARED 1

int main() {
    const int TAMANO = 1024;
    uint16_t dir[TAMANO];
    uint32_t dato[TAMANO];
    for (int i = 0; i < TAMANO; ++i) {
        dir[i] = i;
        dato[i] = i * 2;
    }
    uintptr_t base = mmap(NULL, MOTOR_TAMANO, PROT_READ | PROT_WRITE, MAP_SHARED, 0, "/dev/uio0");
    if (base == MAP_FAILED) {
        perror("mmap");
        return EXIT_FAILURE;
    }
    int n = motor_carga(base, dir, dato, TAMANO);
    printf("%d\n", n);
    munmap(base, MOTOR_TAMANO);
    return 0;
}
