// Codificador convolucional de tasa 1/2: un registro de K-1 bits y dos árboles
// de XOR. Con inicio, el registro vuelve a cero (principio de trama).
module codconv #(
    parameter K = 7,
    parameter G0 = 7'o171,
    parameter G1 = 7'o133
) (
    input  wire clk,
    input  wire rst,
    input  wire inicio,
    input  wire val_ent,
    input  wire u,
    output reg  c0,
    output reg  c1,
    output reg  val_sal
);
    reg  [K-2:0] s;                          // los K-1 bits anteriores
    wire [K-1:0] r = {u, s};                 // el registro completo
    always @(posedge clk) begin
        if (rst || inicio)
            s <= 0;
        else if (val_ent)
            s <= r[K-1:1];
        c0 <= ^(r & G0);
        c1 <= ^(r & G1);
        val_sal <= val_ent && !rst && !inicio;
    end
endmodule
