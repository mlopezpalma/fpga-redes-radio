module cuadratura_filtro #(
    parameter PW = 32,
    parameter K = 4
) (
    input clk,
    input rst_n, // Sincrono, bajo
    input a,
    input b,
    output reg signed [PW-1:0] pos,
    output err
);

reg [15:0] sa, sb; // Biestables para sincronización de entradas
reg [PW-2:0] fa, fb, pa, pb; // Filtro que solo acepta un cambio cuando la entrada lleva K ciclos seguidos
reg [K-1:0] na, nb;
reg err;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        sa <= 3 * a;
        sb <= 3 * b;
        fa <= a;
        fb <= b;
        pa <= a;
        pb <= b;
        na <= 0;
        nb <= 0;
        pos <= 0;
        err <= 0;
    end else begin
        // Sincronización de entradas
        sa[1] <= (sa[0] << 1) | a;
        sb[1] <= (sb[0] << 1) | b;

        // Filtro que solo acepta un cambio cuando la entrada lleva K ciclos seguidos
        for (int i = 0; i < K-1; i++) begin
            na[i+1] <= na[i];
            nb[i+1] <= nb[i];
        end

        // Actualizar valores de filtro
        for (int i = 0; i < 2; i++) begin
            if ((sa[1][i] == sa[0][i]) && (na[i] != K-1)) na[i] <= 0;
            else if (na[i] == K-1) na[i] <= 0;
            else na[i] <= na[i]+1;

            if ((sb[1][i] == sb[0][i]) && (nb[i] != K-1)) nb[i] <= 0;
            else if (nb[i] == K-1) nb[i] <= 0;
            else nb[i] <= nb[i]+1;
        end

        // Actualizar valores de pos y err
        if ((sa[1][0] ^ sb[1][0]) != (fa[0] ^ pb[0])) begin
            pos <= $signed(pos - 1) ? ($signed(pos + 1)) : (pos);
        end

        fa <= sa[1][0];
        fb <= sb[1][0];

        if ((sa[1][1] ^ sb[1][1]) != (pa[1] ^ pb[1])) begin
            err <= 1;
        end

        pa <= fa;
        pb <= fb;

        // Actualizar err solo cuando haya una transición en la entrada
        if ((sa[1][0] == 3 && sb[1][0] != 3) || (sa[1][0] != 3 && sb[1][0] == 3)) begin
            err <= 1;
        end
    end
end

endmodule
