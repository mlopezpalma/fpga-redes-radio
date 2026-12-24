```verilog
module secded #(parameter K=64, parameter R=7, parameter N=72) (
    input clk,
    input rst,
    input cod_val,
    input [K-1:0] dato,
    output reg [N-1:0] pal,
    output reg pal_val,
    input dec_val,
    input [N-1:0] recibida,
    output reg [K-1:0] corregido,
    output reg [R-1:0] sindrome,
    output reg err_simple,
    output reg err_doble,
    output reg dec_val_sal
);

localparam int N_int = N;
localparam int R_int = R;

function [N_int-1:0] paridad;
input [N_int-1:0] v;
input j;
begin
    paridad = 0;
    for (int p = 1; p <= N_int - 1; p = p + 1) begin
        if ((p >> j) & 1) == 1 begin
            paridad = paridad ^ v[p];
        end
    end
endfunction

reg [N_int-1:0] d_r;
reg [N_int-1:0] r_r;
wire cv_r = cod_val & ~rst;
wire dv_r = dec_val & ~rst;

always @(posedge clk) begin
    d_r <= dato;
    r_r <= recibida;
    pal_val <= cv_r;
    dec_val_sal <= dv_r;
end

genvar i, j;
generate
    for (i = 0; i < K; i = i + 1) begin: gen_posiciones
        assign d_r[i] = dato[i];
    end
    for (j = 3; j <= N - 1; j = j + 1) begin: gen_paridad
        if (!is_power_of_two(j)) begin
            pal[j-1] = paridad(d_r, posiciones[j-1]);
        end
    end
endgenerate

always @(posedge clk) begin
    if (rst == 1'b0) begin
        for (i = 0; i < K; i = i + 1) begin
            corregido[i] <= d_r[posiciones[i]];
        end
        sindrome <= {R_int{1'b0}};
        err_simple <= dv_r & pal_val;
        err_doble <= dv_r & ~pal_val;
    end else if (cv_r == 1'b1) begin
        for (i = 3; i <= N - 1; i = i + 1) begin: gen_pal
            if (!is_power_of_two(i)) begin
                pal[i-1] = paridad(r_r, posiciones[i-1]);
            end
        end
        wire pg = ^r_r;
        wire s = {R_int{pg}} - sindrome;
        wire uno = (pg & (s < N));
        wire dos = ((~pg & (s != 0)) | (pg & (s >= N)));
        reg [N_int-1:0] a;
        for (i = 3; i <= N - 1; i = i + 1) begin: gen_a
            if (!is_power_of_two(i)) begin
                a[posiciones[i-1]] = s[i-4];
            end
        end
        corregido <= {K{a[0]}};
        sindrome <= s;
    end
end

function [R_int-1:0] sindrome;
input [N_int-1:0] v;
begin
    sindrome = 0;
    for (j = 3; j <= N - 1; j = j + 1) begin: gen_sindrome
        if (!is_power_of_two(j)) begin
            sindrome[j-4] = paridad(v, posiciones[j-1]);
        end
    end
endfunction

function is_power_of_two;
input p;
begin
    is_power_of_two = (p > 0) && ((p & (p - 1)) == 0);
endfunction

endmodule

// Fichero .hex para $readmemh
// :020000040000000000000000000000000000000