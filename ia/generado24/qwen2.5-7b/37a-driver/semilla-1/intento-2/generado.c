#include "secded.h"

int secded_inicia(uintptr_t base) {
    uint32_t id = SECDED_REG(base, SECDED_ID_OFS);
    if (id != SECDED_ID_RESET) return -1;
    
    // Borra ESTADO escribiendo 1 en sus cuatro campos
    uint32_t estado = SECDED_CAMPO(SECDDED_ESTADO_SIMPLE_MSK | SECDED_ESTADO_DOBLE_MSK | SECDED_ESTADO_DESB_PAL_MSK | SECDED_ESTADO_DESB_DEC_MSK, 1);
    SECDED_REG(base, SECDED_ESTADO_OFS) = estado;
    
    // Pone CTRL.IRQ_EN a 1
    secded_pon_ctrl_irq_en(base, 1);
    
    return 0;
}

void secded_atiende(uintptr_t base) {
    uint32_t estado = SECDED_REG(base, SECDED_ESTADO_OFS);
    if (estado == 0) return; // No hay errores
    
    volatile uint32_t simples = 0, dobles = 0, desbordes = 0;
    
    if (SECDED_CAMPO(estado, SECDED_ESTADO_SIMPLE_MSK)) simples++;
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DOBLE_MSK)) {
        dobles++;
        secded_ultimo_sindrome = SECDED_REG(base, SECDED_SINDROME_OFS);
    }
    
    // Nota: desbordes no tiene MSK ni POS en la definición del macro
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DESB_PAL_MSK)) desbordes++;
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DESB_DEC_MSK)) desbordes++;
    
    secded_simples += simples;
    secded_dobles += dobles;
    secded_desbordes += desbordes;
    
    // Borra exactamente los bits que ha leído a 1 (w1c)
    SECDED_REG(base, SECDED_ESTADO_OFS) = estado;
}

uint32_t secded_campos_a_valor(uint32_t campos, uint32_t valor) {
    return ((valor & campos) << __builtin_ctz(campos)) | (campos & ~valor);
}
