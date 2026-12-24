module crc_paralelo(
    input  wire   clk,
    input  wire   rst,
    input  wire   we,
    input  wire [D-1:0] din,
    output reg [W-1:0] crc,
    output reg         residuo_ok
);

reg [D-1:0] estado;
reg [W-1:0] polinomio_reflejado;

initial begin
    polinomio_reflejado = {POLY, POLY};
end

always @(posedge clk) begin
    if (rst) begin
        crc <= INIT;
        residuo_ok <= 1'b0;
        estado <= '{D{1'b1}};
    end else if (we) begin
        crc <= estado ^ XOROUT;
        if (din[D-1] == polinomio_reflejado[0]) begin
            estado <= {estado[D-2:0], 1'b0};
        end else begin
            estado <= {estado[D-1:0], 1'b0};
        end

        residuo_ok <= (estado == RESIDUO);
    end
end

function [D-1:0] lfsr (
    input [D-1:0] estado,
    input         din
);
    if (din) begin
        lfsr = {estado[D-2], estado[D-3:D], 1'b0};
    end else begin
        lfsr = {estado[D-1:0], 1'b0};
    end
endfunction

always @(posedge clk) begin
    if (rst) begin
        estado <= '{D{1'b1}};
    end else if (we) begin
        estado <= lfsr(estado, din);
    end
end
endmodule
