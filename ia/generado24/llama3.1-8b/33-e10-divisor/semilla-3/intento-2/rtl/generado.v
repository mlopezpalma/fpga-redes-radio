module divisor #(parameter WX = 24, WN = 15) (
    input logic clk,
    input logic rst,
    input logic inicio,
    input wire [WX-1:0] x,
    input wire [WN-1:0] n,
    output logic listo,
    output reg [WX-1:0] q
);

logic [WX-1:0] sum;
logic [WX-1:0] carry;

always @(posedge clk) begin
    if (rst) begin
        q <= 0;
        sum <= 0;
        carry <= 0;
        listo <= 0;
    end else if (inicio) begin
        // carga datos
        q <= x;
        sum <= x;
        carry <= 0;
        listo <= 1;

        // ciclo de carga extra
        #1 clk; // reemplazo de LATENCIA_EXTRA

        // fin del inicio
    end else if (inicio) begin
        listo <= 0;
    end else if (carry) begin
        // resto
        q <= {q[WX-2:0], 1'b0}; // reemplazo de la concatenación incorrecta
        sum <= sum + n;
        carry <= 1;
    end else if (~sum[WX-1] && ~q[WX-1]) begin
        // siguiente bit del cociente
        q <= {q[WX-2:0], 1'b1};
    end else begin
        // fin del conteo
        listo <= 0;
    end
end

endmodule
