// Formateador de mensajes ADS-B a texto: '*', 28 o 14 cifras hexadecimales,
// ';' y '\n'. Salida de bytes con dato_val / dato_listo (la UART de 34a).
module avr (
    input  wire         clk,
    input  wire         rst,
    input  wire [111:0] msg,
    input  wire         largo,
    input  wire         val,
    output wire         listo,      // acepta un mensaje (val && listo)
    output reg  [7:0]   dato,
    output wire         dato_val,
    input  wire         dato_listo
);
    reg  [111:0] sr;                // la cifra que toca, en sr[111:108]
    reg  [4:0]   cnt;               // 0: '*', 1..n: cifras, n+1: ';', n+2: '\n'
    reg  [4:0]   n;
    reg          activo;
    wire [3:0]   nib = sr[111:108];
    wire [7:0]   hex = (nib < 4'd10) ? 8'h30 + nib : 8'h37 + nib;

    assign listo = !activo;
    assign dato_val = activo;

    always @(*)
        if (cnt == 0)          dato = 8'h2A;    // '*'
        else if (cnt <= n)     dato = hex;
        else if (cnt == n + 1) dato = 8'h3B;    // ';'
        else                   dato = 8'h0A;    // '\n'

    always @(posedge clk)
        if (rst) begin
            activo <= 1'b0;
            cnt <= 0;
        end else if (!activo) begin
            if (val) begin
                activo <= 1'b1;
                sr <= msg;
                n <= largo ? 5'd28 : 5'd14;
                cnt <= 0;
            end
        end else if (dato_listo) begin
            if (cnt >= 1 && cnt <= n)
                sr <= {sr[107:0], 4'd0};
            if (cnt == n + 2)
                activo <= 1'b0;
            cnt <= cnt + 1'b1;
        end
endmodule
