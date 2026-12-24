module secded (
    input clk,
    input rst,
    input cod_val,
    input [K - 1:0] dato,
    output reg [N - 1:0] pal,
    output reg pal_val,
    input dec_val,
    input [N - 1:0] recibida,
    output reg [K - 1:0] corregido,
    output reg [R - 1:0] sindrome,
    output reg err_simple,
    output reg err_doble,
    output reg dec_val_sal
);

parameter K = 64;
parameter R = 7;      // menor R con 2^R >= K + R + 1
parameter N = 72;     // K + R + 1

reg [K - 1:0] d_r;
reg [N - 1:0] r_r;
reg cv_r, dv_r;

function es_potencia(p);
    input p;
    reg result;
    begin
        result = (p > 0) && ((p & (p - 1)) == 0);
        return result;
    endfunction

function calcula_pos();
    reg [N:0] posiciones[N];
    integer i, cuenta;
    begin
        for (i = 3; i < N; i++) begin
            if (!es_potencia(i)) begin
                posiciones[cuenta] = i;
                cuenta++;
            end
        end
        return posiciones;
    endfunction

reg [N - 1:0] POS;

integer j;

always @(posedge clk)
begin
    // registros de entrada
    d_r <= dato;
    r_r <= recibida;
    cv_r <= cod_val & ~rst;
    dv_r <= dec_val & ~rst;

    // codificador
    reg [N - 1:0] x;
    begin
        x = '0;
        for (i = 0; i < K; i++) begin
            x[POS[i]] = d_r[i];
        end
        for (j = 0; j < R; j++) begin
            x[2 ** j] = paridad(x, j);
        end
        x[0] = ~x[N - 1:1];
        pal <= x;
    end

    // decodificador
    reg [R - 1:0] s;
    reg pg, uno, dos;
    reg [N - 1:0] a;
    begin
        for (j = 0; j < R; j++) begin
            s[j] = paridad(r_r, j);
        end
        pg = ~r_r;
        uno = pg & (s[N]);
        dos = ((~pg) & (s != 0)) | (pg & (s >= N));
        a = r_r;
        if (uno == 1'b1) begin
            a[to_integer(s)] = ~a[to_integer(s)];
        end
        for (i = 0; i < K; i++) begin
            corregido[i] = a[POS[i]];
        end
        sindrome <= s;
        err_simple <= dv_r & uno;
        err_doble <= dv_r & dos;

        if (rst == 1'b1) begin
            pal_val <= 0;
            dec_val_sal <= 0;
        else begin
            pal_val <= cv_r;
            dec_val_sal <= dv_r;
        end
    end
end

function paridad(v, j);
    input [N - 1:0] v;
    integer j;
    reg result;
    begin
        result = 1'b0;
        for (i = 1; i < N; i++) begin
            if ((to_integer(i) >> j) == 1'b1) begin
                result = ~result ^ v[i];
            end
        end
        return result;
    endfunction

endmodule
