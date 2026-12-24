// Nodo CAN 2.0A mínimo: temporización del bit con sincronización dura y
// resincronización (SJW), relleno, CRC-15, arbitraje por bits y ACK. Tramas de
// datos estándar; sin tramas de error ni contadores (tras un error, espera 11
// bits recesivos y vuelve a intentarlo). 0 = dominante, 1 = recesivo.
module can_nodo #(
    parameter BRP   = 2,          // ciclos de reloj por cuanto (tq)
    parameter TSEG1 = 6,          // PROP_SEG + PHASE_SEG1, en tq
    parameter TSEG2 = 3,          // PHASE_SEG2, en tq
    parameter SJW   = 2           // salto máximo de resincronización, en tq
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        can_rx,    // el bus, asíncrono
    output reg         can_tx,
    input  wire        tx_pet,    // pide enviar (se guarda si no hay otra)
    input  wire [10:0] tx_id,
    input  wire [3:0]  tx_dlc,
    input  wire [63:0] tx_datos,  // byte 0 en [63:56]
    output reg         tx_pend,   // petición sin enviar todavía
    output reg         tx_hecho,  // pulso: trama enviada y reconocida
    output reg         tx_perdido,// pulso: arbitraje perdido (se reintenta)
    output reg         rx_val,    // pulso: trama recibida sin error
    output reg  [10:0] rx_id,
    output reg  [3:0]  rx_dlc,
    output reg  [63:0] rx_datos,
    output reg         rx_err,    // pulso: relleno, forma, bit o CRC
    output reg         pm         // pulso en el punto de muestreo
);
    // ------------------------------------------------ temporización del bit
    reg  [1:0] sinc;
    reg        r_ant;
    always @(posedge clk) begin
        sinc <= {sinc[0], can_rx};
        r_ant <= sinc[1];
    end
    wire r = sinc[1];
    wire flanco = r_ant & ~r;     // de recesivo a dominante

    localparam REPOSO = 3'd0, TRAMA = 3'd1, ESPERA = 3'd2;
    reg  [2:0] est;
    reg  [7:0] cnt;               // ciclos dentro del tq
    reg  [5:0] pos;               // tq dentro del bit
    reg  [5:0] ext, acorta;       // PHASE_SEG1 alargado, PHASE_SEG2 acortado
    reg        resinc;            // ya hubo una resincronización en este bit
    wire       tq = (cnt == BRP - 1);
    wire [5:0] fin_bit = TSEG1 + ext + TSEG2 - acorta;
    wire       reposo_bus = (est != TRAMA);
    wire       duro = flanco && reposo_bus;
    wire       tarde = !resinc && pos != 0 && pos <= TSEG1 + ext;
    wire       pronto = !resinc && pos > TSEG1 + ext;
    wire [5:0] e_pronto = fin_bit + 6'd1 - pos;    // tq que se adelanta el bit
    reg        inicio, muestra;

    always @(posedge clk) begin
        inicio <= 1'b0;
        muestra <= 1'b0;
        if (rst) begin
            cnt <= 0; pos <= 0; ext <= 0; acorta <= 0; resinc <= 1'b0;
        end else if (duro || (flanco && pronto && e_pronto <= SJW)) begin
            cnt <= 0; pos <= 0; ext <= 0; acorta <= 0;   // el flanco abre el bit
            resinc <= !duro;
            inicio <= 1'b1;
        end else begin
            if (flanco && tarde && can_tx) begin         // flanco tarde: alarga
                ext <= (pos < SJW) ? pos : SJW;
                resinc <= 1'b1;
            end else if (flanco && pronto) begin         // pronto: acorta
                acorta <= SJW;
                resinc <= 1'b1;
            end
            cnt <= tq ? 8'd0 : cnt + 8'd1;
            if (tq) begin
                if (pos == TSEG1 + ext)
                    muestra <= 1'b1;
                if (pos >= fin_bit) begin
                    pos <= 0; ext <= 0; acorta <= 0; resinc <= 1'b0;
                    inicio <= 1'b1;
                end else
                    pos <= pos + 6'd1;
            end
        end
    end

    // ------------------------------------------------ trama
    reg  [6:0]  n;                // bit de la trama sin relleno
    reg  [6:0]  ld;               // bits de datos: 8·min(DLC, 8)
    reg  [2:0]  igual;            // bits iguales seguidos
    reg         ultimo, en_tx, crc_ok, ack_ok;
    reg  [14:0] crc;
    reg  [81:0] tsh;              // id, RTR, IDE, r0, DLC y datos por enviar
    reg  [63:0] dsh;
    reg  [3:0]  cuenta;           // bits recesivos en ESPERA
    reg  [10:0] p_id;
    reg  [3:0]  p_dlc;
    reg  [63:0] p_datos;
    wire        b = r;
    wire [14:0] crc_sig = {crc[13:0], 1'b0} ^ ((b ^ crc[14]) ? 15'h4599 : 15'h0);
    wire        relleno = (n <= 7'd34 + ld) && (igual == 3'd5);
    wire [6:0]  fin_crc = 7'd33 + ld;
    wire [3:0]  dlc_sig = {rx_dlc[2:0], b};

    always @(posedge clk) begin
        tx_hecho <= 1'b0; tx_perdido <= 1'b0; rx_val <= 1'b0; rx_err <= 1'b0;
        pm <= muestra;
        if (tx_pet && !tx_pend) begin
            tx_pend <= 1'b1;
            p_id <= tx_id; p_dlc <= tx_dlc; p_datos <= tx_datos;
        end
        if (rst) begin
            est <= ESPERA; cuenta <= 0; en_tx <= 1'b0; can_tx <= 1'b1;
            tx_pend <= 1'b0;
        end else if (inicio) begin                    // qué se pone en el bus
            if (est == REPOSO) begin
                en_tx <= tx_pend;                     // SOF si hay petición
                can_tx <= ~tx_pend;
                tsh <= {p_id, 3'b000, p_dlc, p_datos};
            end else if (est == TRAMA && en_tx) begin
                if (relleno)
                    can_tx <= ~ultimo;
                else if (n < 7'd19 + ld)
                    can_tx <= tsh[81];
                else if (n <= fin_crc)
                    can_tx <= crc[14];                // el resto sale por arriba
                else
                    can_tx <= 1'b1;                   // delimitadores, ACK, EOF
            end else if (est == TRAMA && n == fin_crc + 7'd2 && crc_ok)
                can_tx <= 1'b0;                       // ACK del receptor
            else
                can_tx <= 1'b1;
        end else if (muestra) begin                   // qué se lee del bus
            case (est)
                ESPERA: begin                         // 11 recesivos: bus libre
                    cuenta <= b ? cuenta + 4'd1 : 4'd0;
                    if (b && cuenta == 4'd10) est <= REPOSO;
                end
                REPOSO: if (!b) begin                 // SOF
                    est <= TRAMA; n <= 7'd1; igual <= 3'd1; ultimo <= 1'b0;
                    crc <= 15'h0; ld <= 7'd0; crc_ok <= 1'b0;
                    if (en_tx && can_tx) en_tx <= 1'b0;
                end else
                    en_tx <= 1'b0;
                TRAMA: begin
                    if (relleno) begin
                        if (b == ultimo || (en_tx && b != can_tx)) begin
                            rx_err <= 1'b1; est <= ESPERA; cuenta <= 0;
                            en_tx <= 1'b0;
                        end
                        ultimo <= b; igual <= 3'd1;
                    end else begin
                        n <= n + 7'd1;
                        if (n <= fin_crc) begin
                            igual <= (b == ultimo) ? igual + 3'd1 : 3'd1;
                            ultimo <= b;
                            crc <= crc_sig;
                        end
                        if (n < 7'd19 + ld) tsh <= {tsh[80:0], 1'b0};
                        if (n <= 7'd11) rx_id <= {rx_id[9:0], b};
                        if (n >= 7'd15 && n <= 7'd18) rx_dlc <= dlc_sig;
                        if (n == 7'd18)
                            ld <= (dlc_sig[3] ? 7'd8 : {3'd0, dlc_sig}) << 3;
                        if (n >= 7'd19 && n < 7'd19 + ld) dsh <= {dsh[62:0], b};
                        if (n == fin_crc) crc_ok <= (crc_sig == 15'h0);
                        if (en_tx && n <= 7'd12 && can_tx && !b) begin
                            en_tx <= 1'b0;            // arbitraje perdido
                            tx_perdido <= 1'b1;
                        end else if ((en_tx && n != fin_crc + 7'd2 && b != can_tx)
                            || (!b && (n == fin_crc + 7'd1 || n >= fin_crc + 7'd3))
                            || (!en_tx && n == fin_crc + 7'd1 && !crc_ok)) begin
                            rx_err <= 1'b1;           // bit, forma o CRC
                            est <= ESPERA; cuenta <= 0; en_tx <= 1'b0;
                        end
                        if (n == fin_crc + 7'd2) ack_ok <= !b;
                        if (n == fin_crc + 7'd10) begin        // último bit de EOF
                            if (en_tx && ack_ok) begin
                                tx_hecho <= 1'b1; tx_pend <= 1'b0;
                            end else if (!en_tx) begin
                                rx_val <= 1'b1;
                                rx_datos <= dsh << (7'd64 - ld);
                            end
                        end
                        if (en_tx && n == fin_crc + 7'd3 && !ack_ok) begin
                            rx_err <= 1'b1;           // nadie reconoció la trama
                            est <= ESPERA; cuenta <= 0; en_tx <= 1'b0;
                        end
                        if (n == fin_crc + 7'd13) begin        // fin de la pausa
                            est <= REPOSO; en_tx <= 1'b0;
                        end
                    end
                end
                default: est <= ESPERA;
            endcase
        end
    end
endmodule
