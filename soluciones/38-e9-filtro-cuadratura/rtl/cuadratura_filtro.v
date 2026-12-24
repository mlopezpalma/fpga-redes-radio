// Ejercicio 33.9: el decodificador de 38a con un filtro de pulsos cortos.
// Una entrada filtrada solo cambia cuando la sincronizada lleva K ciclos
// seguidos con el valor nuevo: los pulsos de menos de K ciclos no cuentan.
module cuadratura_filtro #(
    parameter PW = 32,
    parameter K  = 4               // ciclos de confirmación (>= 1, < 16)
) (
    input  wire                 clk,
    input  wire                 rst,
    input  wire                 a, b,
    output reg  signed [PW-1:0] pos,
    output reg                  err
);
    reg [1:0] sa, sb;              // sincronizador
    reg       fa, fb, pa, pb;      // filtradas y su valor anterior
    reg [3:0] na, nb;              // ciclos seguidos con el valor nuevo
    always @(posedge clk) begin
        sa <= rst ? {2{a}} : {sa[0], a};
        sb <= rst ? {2{b}} : {sb[0], b};
        if (rst) begin
            fa <= a;  fb <= b;  pa <= a;  pb <= b;  na <= 0;  nb <= 0;
        end else begin
            pa <= fa;  pb <= fb;
            if (sa[1] == fa) na <= 0;
            else if (na == K - 1) begin fa <= sa[1];  na <= 0; end
            else na <= na + 1'b1;
            if (sb[1] == fb) nb <= 0;
            else if (nb == K - 1) begin fb <= sb[1];  nb <= 0; end
            else nb <= nb + 1'b1;
        end
    end
    wire ca = fa ^ pa, cb = fb ^ pb, atras = pa ^ fb;
    always @(posedge clk) begin
        if (rst) begin
            pos <= 0;  err <= 1'b0;
        end else begin
            if (ca ^ cb) pos <= atras ? pos - 1'b1 : pos + 1'b1;
            if (ca & cb) err <= 1'b1;
        end
    end
endmodule
