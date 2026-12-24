// Maestro SPI de 8 bits, el más significativo primero, con los cuatro modos.
// SCK dura 2·div ciclos de reloj; cs_n baja con la primera palabra y sube
// tras la palabra marcada con `ultimo` (varias palabras por transacción).
module spi (
    input  wire       clk,
    input  wire       rst,
    input  wire       inicio,       // inicio && listo: empieza una palabra
    input  wire [7:0] tx_dato,
    input  wire       ultimo,       // cs_n sube al acabar esta palabra
    input  wire       cpol,         // nivel de SCK en reposo
    input  wire       cpha,         // 0: muestrea en el primer flanco
    input  wire [7:0] div,          // medio periodo de SCK en ciclos (≥ 1)
    output wire       listo,
    output reg  [7:0] rx_dato,
    output reg        rx_val,       // un ciclo: palabra recibida
    output reg        sck,
    output reg        mosi,
    input  wire       miso,
    output reg        cs_n
);
    reg       ocupado, fin, fase;
    reg [7:0] cuenta, medio, sr_tx, sr_rx;
    reg [4:0] e;                    // flanco de SCK: 0..15, y 16 = cola
    assign listo = !ocupado;
    wire muestrea = (e[0] == fase); // CPHA = 0: flancos pares; 1: impares

    always @(posedge clk) begin
        rx_val <= 1'b0;
        if (rst) begin
            ocupado <= 1'b0;
            cs_n <= 1'b1;
            sck <= 1'b0;
            mosi <= 1'b0;
            rx_dato <= 8'd0;
        end else if (!ocupado) begin
            if (inicio) begin
                ocupado <= 1'b1;
                cs_n <= 1'b0;
                sck <= cpol;
                fase <= cpha;
                fin <= ultimo;
                medio <= div - 1'b1;
                cuenta <= 8'd0;
                e <= 5'd0;
                if (!cpha) begin    // el primer bit, antes del primer flanco
                    mosi <= tx_dato[7];
                    sr_tx <= {tx_dato[6:0], 1'b0};
                end else
                    sr_tx <= tx_dato;
            end
        end else if (cuenta != medio)
            cuenta <= cuenta + 1'b1;
        else begin                          // medio periodo cumplido
            cuenta <= 8'd0;
            if (e == 5'd16) begin           // cola: medio periodo tras el último
                ocupado <= 1'b0;
                rx_dato <= sr_rx;
                rx_val <= 1'b1;
                if (fin)
                    cs_n <= 1'b1;
            end else begin
                sck <= ~sck;
                e <= e + 1'b1;
                if (muestrea)
                    sr_rx <= {sr_rx[6:0], miso};
                else if (e != 5'd15) begin  // flanco de cambio
                    mosi <= sr_tx[7];
                    sr_tx <= {sr_tx[6:0], 1'b0};
                end
            end
        end
    end
endmodule
