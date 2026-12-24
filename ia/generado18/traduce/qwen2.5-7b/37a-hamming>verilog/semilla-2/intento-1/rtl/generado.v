module secded #(
    parameter K = 64,
    parameter R = 7,
    parameter N = 72
) (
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

function [N-1:0] calcula_pos;
    input [31:0] i;
    if (i < 3) begin
        calcula_pos = 0;
    end else begin
        for (integer p = 3; p <= N - 1; p = p + 1) begin
            if (!is_power_of_two(p)) begin
                calcula_pos[p] = 1;
            end
        end
    end
endfunction

function [0:0] is_power_of_two;
    input [31:0] i;
    is_power_of_two = (i > 0) && ((i & (i - 1)) == 0);
endfunction

function [N-1:0] paridad;
    input [N-1:0] v;
    input [31:0] j;
    reg a = 0;
    for (integer p = 1; p <= N - 1; p = p + 1) begin
        if (v[p] == 1'b1) begin
            a = a ^ v[p];
        end
    end
    paridad = a;
endfunction

reg [K-1:0] d_r;
reg [N-1:0] r_r;
reg cv_r, dv_r;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        pal_val <= 0;
        dec_val_sal <= 0;
    end else begin
        d_r <= dato;
        r_r <= recibida;
        cv_r <= cod_val & ~rst;
        dv_r <= dec_val & ~rst;
    end
end

always @(posedge clk) begin
    reg [N-1:0] x;
    reg [R-1:0] s;
    reg pg, uno, dos;
    reg [N-1:0] a;
    reg [K-1:0] d;

    x = 32'b0;
    for (integer i = 0; i < K; i = i + 1) begin
        x[calcula_pos(i)] = d_r[i];
    end
    for (integer j = 0; j < R; j = j + 1) begin
        x[2 ** j] = paridad(x, j);
    end
    x[0] = ^x[N-1:1];
    pal <= x;

    s = 32'b0;
    for (integer j = 0; j < R; j = j + 1) begin
        s[j] = paridad(r_r, j);
    end

    pg = ^r_r;
    uno = pg & (s < N);
    dos = ((~pg) & (s != 0)) | (pg & (s >= N));

    a = r_r;
    if (uno == 1'b1) begin
        a[signed(s)] = ~a[signed(s)];
    end

    for (integer i = 0; i < K; i = i + 1) begin
        d[i] = a[calcula_pos(i)];
    end

    corregido <= d;
    sindrome <= s;
    err_simple <= dv_r & uno;
    err_doble <= dv_r & dos;

    pal_val <= cv_r;
    dec_val_sal <= dv_r;
end
endmodule
