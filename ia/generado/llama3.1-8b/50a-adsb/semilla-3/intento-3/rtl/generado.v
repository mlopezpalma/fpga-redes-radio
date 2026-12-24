module adsb_rx #(parameter W = 12, parameter K = 4)(
    input wire clk,
    input wire rst,
    input wire [W-1:0] i_in,
    input wire [W-1:0] q_in,
    input wire val_in,

    output reg [(W*2)-1:0] mag,
    output reg [(W*2)-1:0] det,
    output reg [(W*2)-1:0] datos,
    output reg mitad,
    output reg bit_ppm,
    output reg nbit,
    output reg msg_val,

    output [112-1:0] msg,
    output [24-1:0] sindrome
);

reg [(W*16)-1:0] ventana;
reg [(W*16)-1:0] ventana_anterior;

reg [(W*4)-1:0] p, s;
reg [(W*4)-1:0] e0, e1, e2, e3, e6, e7, e8, e9;

reg [(W*24)-1:0] paridad;
reg [(W*24)-1:0] mensaje;

wire umbral = (120 << (W*4));
wire k = (K << (W));

function function detecta(input [(W*16)-1:0] ventana, input wire umbral, input wire k);
begin
    reg [(W*4)-1:0] p, s;
    // Calcula suma de pulsos y silencios
    p = (ventana[PULSOS[0]] + ventana[PULSOS[2]] + ventana[PULSOS[3]] + ventana[PULSOS[4]]);
    s = (ventana[SILENCIO[0]] + ventana[SILENCIO[1]] + ventana[SILENCIO[2]] + ventana[SILENCIO[3]] +
        ventana[SILENCIO[4]] + ventana[SILENCIO[5]]);

    // Verifica la forma correcta del preámbulo
    return ((p > umbral) && (3 * p > 2 * k * s));
end

function function paridad(input [(W*24)-1:0] mensaje);
begin
    reg [(W*24)-1:0] s;
    s = 0;
    for (int i = 23; i >= 0; i--) begin
        if ((mensaje[i]) == 1) begin
            s |= (POLY << (24 - i));
        end else begin
            s |= 0 << (24 - i);
        end
    end

    return ((s << 1) & 0xFFFFFF) ^ (POLY if (s[23] == 1) else 0);
end

function function paso_crc(input [(W*24)-1:0] s, input wire b);
begin
    reg [(W*24)-1:0] fb;

    fb = ((s >> 23) ^ b) & 1;
    return ((s << 1) & 0xFFFFFF) ^ (POLY if (fb == 1) else 0);
end

function function magnitud(input [(W*2)-1:0] i, input [(W*2)-1:0] q);
begin
    reg [(W*2)-1:0] a, b;

    a = abs(i);
    b = abs(q);

    return max(a, b) + (min(a, b) >> 1);
end

function function max(input [(W*2)-1:0] a, input [(W*2)-1:0] b);
begin
    reg [(W*2)-1:0] resultado;

    if (a > b)
        resultado = a;
    else
        resultado = b;

    return resultado;
end

function function min(input [(W*2)-1:0] a, input [(W*2)-1:0] b);
begin
    reg [(W*2)-1:0] resultado;

    if (a < b)
        resultado = a;
    else
        resultado = b;

    return resultado;
end

always @(posedge clk) begin
    if (rst) begin
        ventana <= {{(W*16){1'b0}}, 0};
        ventana_anterior <= {{(W*16){1'b0}}, 0};
        p <= 0;
        s <= 0;
        e0 <= 0;
        e1 <= 0;
        e2 <= 0;
        e3 <= 0;
        e6 <= 0;
        e7 <= 0;
        e8 <= 0;
        e9 <= 0;
        paridad <= 0;
        mensaje <= 0;
    end else begin
        // Actualiza ventana
        ventana_anterior <= ventana;
        ventana[1:16] <= ventana[2:17];
        ventana[0] <= magnitud(i_in, q_in);

        // Detecta preámbulo
        if (detecta(ventana, umbral, k)) begin
            datos <= 0;
            mitad <= 0;
            bit_ppm <= 0;
            nbit <= 1;
            msg_val <= 0;

            // Calcula paridad de los pulsos y silencios
            p = (e0 + e2 + e7 + e9);
            s = (e4 + e5 + e11 + e12 + e13 + e14);

            // Verifica la forma correcta del preámbulo
            if ((p > umbral) && (3 * p > 2 * k * s)) begin
                if ((e0 > e1) && (e1 < e2) && (e2 > e3) && (e6 < e7) && (e7 > e8) && (e9 > e8)) begin
                    datos <= 1;
                    mitad <= 0;
                    bit_ppm <= 0;
                    nbit <= 0;

                    // Calcula paridad de los bits
                    mensaje = 0;
                    for (int i = 112; i >= 0; i--) begin
                        if (ventana[16+i] > ventana[17+i]) begin
                            mensaje |= 1 << (112 - i);
                        end else begin
                            mensaje |= 0 << (112 - i);
                        end
                    end

                    // Calcula síndrome
                    paridad = paridad(mensaje[-24:]);
                    sindrome = mensaje[-24:] ^ ventana[16+112-24];
                end
            end
        end else begin
            if (!datos) begin
                datos <= 0;
                mitad <= 0;
                bit_ppm <= 0;
                nbit <= 1;
                msg_val <= 0;
            end

            // Actualiza bits de preámbulo
            if (mitad == 0) begin
                e0 <= ventana[16];
                e1 <= ventana[17];
                e2 <= ventana[18];
                e3 <= ventana[19];
                e6 <= ventana[20];
                e7 <= ventana[21];
                e8 <= ventana[22];
                e9 <= ventana[23];
            end else begin
                if (ventana[16] > ventana[17]) begin
                    bit_ppm <= 1;
                end else begin
                    bit_ppm <= 0;
                end

                // Actualiza mensaje y síndrome
                mensaje = mensaje << (112 - nbit);
                paridad = paridad(mensaje[-24:]);
                sindrome = mensaje[-24:] ^ ventana[16+112-24];
            end
        end
    end

    mag <= ventana;
    det <= p;
end
