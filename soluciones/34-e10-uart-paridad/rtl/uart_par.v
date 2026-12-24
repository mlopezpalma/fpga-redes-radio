// Ejercicio 10: la UART de 34a con paridad par (8E1). El emisor añade el bit
// ^dato; el receptor lo comprueba y avisa con rx_err_par.
module uart_par #(
    parameter F_CLK = 27_000_000,   // Hz (Tang Nano 20K)
    parameter BAUD = 115_200,
    parameter OS = 16,              // ticks por bit, potencia de 2
    parameter ACC = 16              // bits del acumulador de ticks
) (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] tx_dato,
    input  wire       tx_val,
    output wire       tx_listo,     // tx_val && tx_listo: el byte entra
    output reg        txd,
    input  wire       rxd,
    output reg  [7:0] rx_dato,
    output reg        rx_val,       // un ciclo: byte bueno en rx_dato
    output reg        rx_err,       // un ciclo: bit de parada a 0
    output reg        rx_err_par    // un ciclo: paridad mal (byte descartado)
);
    // incremento: OS·BAUD·2^ACC / F_CLK, redondeado
    localparam [ACC:0] INC = (64'd1 * OS * BAUD * (64'd1 << ACC) + F_CLK / 2)
                             / F_CLK;
    localparam CB = $clog2(OS);

    reg [ACC-1:0] acc;
    reg           tick;             // el acarreo del acumulador
    always @(posedge clk)
        if (rst) {tick, acc} <= 0;
        else     {tick, acc} <= acc + INC;

    // ---- emisor: 11 bits de OS ticks cada uno, empezando en un tick
    reg [10:0]   trama;             // parada, paridad, dato, arranque
    reg [3:0]    quedan;
    reg [CB-1:0] ctx;
    reg          ocupado;
    assign tx_listo = !ocupado;

    always @(posedge clk)
        if (rst) begin
            txd <= 1'b1;
            ocupado <= 1'b0;
        end else if (!ocupado) begin
            if (tx_val) begin
                trama <= {1'b1, ^tx_dato, tx_dato, 1'b0};
                quedan <= 4'd11;
                ctx <= 0;
                ocupado <= 1'b1;
            end
        end else if (tick) begin
            ctx <= ctx + 1'b1;
            if (ctx == 0) begin
                if (quedan == 0)
                    ocupado <= 1'b0;
                else begin
                    txd <= trama[0];
                    trama <= trama >> 1;
                    quedan <= quedan - 1'b1;
                end
            end
        end

    // ---- receptor: sincronizador, flanco de arranque y muestra en el centro
    localparam REPOSO = 3'd0, ARRANQUE = 3'd1, DATOS = 3'd2, PARADA = 3'd3,
               PARIDAD = 3'd4;
    reg [1:0]    sinc;
    reg [2:0]    estado;
    reg          par;
    reg [CB-1:0] crx;
    reg [2:0]    nbit;
    reg [7:0]    sr;
    wire         rx = sinc[1];

    always @(posedge clk) begin
        rx_val <= 1'b0;
        rx_err <= 1'b0;
        rx_err_par <= 1'b0;
        if (rst) begin
            sinc <= 2'b11;
            estado <= REPOSO;
            rx_dato <= 8'd0;
        end else begin
            sinc <= {sinc[0], rxd};
            if (tick)
                case (estado)
                default: estado <= REPOSO;
                REPOSO:
                    if (!rx) begin
                        estado <= ARRANQUE;
                        crx <= 0;
                    end
                ARRANQUE: begin             // OS/2 ticks: centro del arranque
                    crx <= crx + 1'b1;
                    if (crx == OS / 2 - 1) begin
                        estado <= rx ? REPOSO : DATOS;   // pulso corto: no
                        crx <= 0;
                        nbit <= 0;
                    end
                end
                DATOS: begin                // OS ticks: centro de cada bit
                    crx <= crx + 1'b1;
                    if (crx == OS - 1) begin
                        sr <= {rx, sr[7:1]};
                        nbit <= nbit + 1'b1;
                        if (nbit == 7)
                            estado <= PARIDAD;
                    end
                end
                PARIDAD: begin
                    crx <= crx + 1'b1;
                    if (crx == OS - 1) begin
                        par <= rx ^ (^sr);      // 1: número impar de unos
                        estado <= PARADA;
                    end
                end
                PARADA: begin
                    crx <= crx + 1'b1;
                    if (crx == OS - 1) begin
                        estado <= REPOSO;
                        if (!rx)
                            rx_err <= 1'b1;
                        else if (par)
                            rx_err_par <= 1'b1;
                        else begin
                            rx_dato <= sr;
                            rx_val <= 1'b1;
                        end
                    end
                end
                endcase
        end
    end
endmodule
