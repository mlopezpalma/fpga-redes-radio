// 16a en una Tang Nano: el correlador recibe el patrón o el ruido de un LFSR,
// una muestra por ciclo; el LED 0 se enciende si el bloque supera el umbral.
module top_correlador #(
    parameter UMBRAL = 0                // Σc²/2, lo pasa construir.py
) (
    input  wire       clk,              // 27 MHz
    input  wire       reset_pulsado,    // 1 = reset (o 0 fijo)
    input  wire       ruido,            // 1 = entra el LFSR en vez del patrón
    output wire [1:0] led_n             // activos a nivel bajo
);
    wire rst;
    arranque a (.clk(clk), .pulsado(reset_pulsado), .rst(rst));

    reg signed [7:0] pat [0:63];
    initial $readmemh("coef.hex", pat);
    reg [5:0]  ks = 0;
    reg [15:0] lfsr = 16'hACE1;         // Galois, x^16+x^14+x^13+x^11+1
    reg signed [7:0] xr;
    reg        vr = 1'b0;
    wire [15:0] lfsr_s = {1'b0, lfsr[15:1]} ^ (lfsr[0] ? 16'hB400 : 16'h0);
    always @(posedge clk) begin
        xr <= ruido ? lfsr_s[7:0] : pat[ks];
        if (rst) begin
            vr <= 1'b0;
            ks <= 0;
        end else begin
            vr   <= 1'b1;
            ks   <= ks + 1'b1;
            lfsr <= lfsr_s;
        end
    end

    wire signed [21:0] y;
    wire listo;
    correlador u (.clk(clk), .rst(rst), .val(vr), .x(xr), .y(y), .listo(listo));

    reg det = 1'b0;
    reg [24:0] latido = 0;
    always @(posedge clk) begin
        latido <= latido + 1'b1;
        if (listo)
            det <= (y > UMBRAL);
    end
    assign led_n = ~{latido[24], det};
endmodule
