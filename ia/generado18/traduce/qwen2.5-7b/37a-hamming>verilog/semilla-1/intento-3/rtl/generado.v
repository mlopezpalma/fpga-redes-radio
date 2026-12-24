module secded (
    input wire clk,
    input wire rst,
    input cod_val,
    input [63:0] dato,
    output reg [71:0] pal,
    output reg pal_val,
    input dec_val,
    input [71:0] recibida,
    output reg [63:0] corregido,
    output reg [6:0] sindrome,
    output reg err_simple,
    output reg err_doble,
    output reg dec_val_sal
);

// Parámetros
parameter K = 64;
parameter R = 7;
parameter N = 72;

function is_power_of_two;
input integer p;
begin
    is_power_of_two = (p > 0) && ((p & (p - 1)) == 0);
end

// Función para calcular la paridad
function [N-1:0] calculate_parity;
input [N-1:0] v;
input integer j;
begin
    calculate_parity = 0;
    for (integer p = 1; p <= N - 1; p = p + 1) begin
        if (((p >> j) & 1) == 1) begin
            calculate_parity = calculate_parity ^ v[p];
        end
    end
end

// Posiciones de Hamming
integer posiciones [0:K-1] = '{3,5,6,9,10,12,17};
reg [N-1:0] d_r;
reg [N-1:0] r_r;
wire cv_r = cod_val & ~rst;
wire dv_r = dec_val & ~rst;

always @(posedge clk) begin
    d_r <= dato;
    r_r <= recibida;
    pal_val <= cv_r;
    dec_val_sal <= dv_r;
end

// Codificador
always @(posedge clk) begin
    if (rst == 1'b0) begin
        for (integer i = 0; i < K; i = i + 1) begin
            d_r[posiciones[i]] = dato[i];
        end
        pal <= {N{1'b0}};
        sindrome <= {R{1'b0}};
    end else if (cv_r == 1'b1) begin
        for (integer j = 3; j <= N - 1; j = j + 1) begin: gen_pal
            if (!is_power_of_two(j)) begin
                pal[j-1] = calculate_parity(d_r, posiciones[j-1]);
            end
        end
    end
end

// Decodificador
always @(posedge clk) begin
    if (rst == 1'b0) begin
        corregido <= {K{1'b0}};
        sindrome <= {R{1'b0}};
        err_simple <= dv_r & pal_val;
        err_doble <= dv_r & ~pal_val;
    end else if (cv_r == 1'b1) begin
        for (integer j = 3; j <= N - 1; j = j + 1) begin: gen_pal
            if (!is_power_of_two(j)) begin
                sindrome[j-4] = calculate_parity(r_r, posiciones[j-1]);
            end
        end
        wire pg = ^r_r;
        reg [N-1:0] a;
        for (integer j = 3; j <= N - 1; j = j + 1) begin: gen_a
            if (!is_power_of_two(j)) begin
                a[posiciones[j-1]] = sindrome[j-4];
            end
        end
        corregido <= {K{a[0]}};
    end
end

endmodule
