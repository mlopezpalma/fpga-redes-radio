module secded #(
    parameter K = 64,
    parameter R = 7,
    parameter N = 72
) (
    input wire clk,
    input wire rst,
    input wire cod_val,
    input wire [K-1:0] dato,
    output reg [N-1:0] pal,
    output reg pal_val,
    input wire dec_val,
    input wire [N-1:0] recibida,
    output reg [K-1:0] corregido,
    output reg [R-1:0] sindrome,
    output reg err_simple,
    output reg err_doble,
    output reg dec_val_sal
);

    typedef bit [31:0] posiciones_t;

    function automatic posiciones_t calcula_pos();
        integer r, cuenta = 0;
        for (integer p = 3; p < N; p = p + 1) begin
            if (!is_power_of_two(p)) begin
                r[cuenta] = p;
                cuenta = cuenta + 1;
            end
        end
        return r;
    endfunction

    function automatic bit a_bit(input boolean c);
        return c ? 1'b1 : 1'b0;
    endfunction

    function automatic bit paridad(input bit [N-1:0] v, input integer j);
        bit a = 1'b0;
        for (integer p = 1; p < N; p = p + 1) begin
            if ({p}{32} & {j}{32}) == 1'b1 begin
                a = a ^ v[p];
            end
        end
        return a;
    endfunction

    wire [K-1:0] d_r;
    wire [N-1:0] r_r;
    reg cv_r, dv_r;

    always @(posedge clk) begin
        if (rst) begin
            pal_val <= 1'b0;
            dec_val_sal <= 1'b0;
        end else begin
            d_r <= dato;
            r_r <= recibida;
            cv_r <= cod_val & ~rst;
            dv_r <= dec_val & ~rst;
        end

        // Codificador
        wire [N-1:0] x = '0;
        for (integer i = 0; i < K; i = i + 1) begin
            x[calcula_pos()[i]] <= d_r[i];
        end
        for (integer j = 0; j < R; j = j + 1) begin
            x[{2**j}] <= paridad(x, j);
        end
        x[0] <= ^x[N-1:1];
        pal <= x;

        // Decodificador
        wire [R-1:0] s;
        for (integer j = 0; j < R; j = j + 1) begin
            s[j] <= paridad(r_r, j);
        end
        wire pg = ^r_r;
        wire uno = pg & a_bit(s < N);
        wire dos = ((~pg & a_bit(s != 0)) | (pg & a_bit(s >= N)));
        reg [N-1:0] a = r_r;
        if (uno == 1'b1) begin
            a[s[0]] <= ~a[s[0]];
        end
        for (integer i = 0; i < K; i = i + 1) begin
            corregido[i] <= a[calcula_pos()[i]];
        end
        sindrome <= s;
        err_simple <= dv_r & uno;
        err_doble <= dv_r & dos;
        dec_val_sal <= dv_r;
    end

endmodule

function automatic bit is_power_of_two(input integer p);
    return (p > 0) && ((p & (p - 1)) == 0);
endfunction
