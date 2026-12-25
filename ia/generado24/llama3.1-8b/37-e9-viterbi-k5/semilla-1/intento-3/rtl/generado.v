module viterbi_k5(
    input clk,
    input rst,
    input inicio,
    input [2:0] r0,
    input [2:0] r1,
    output reg val_ent,
    output reg [7:0] pos_sal,
    output reg ocupado,
    output reg bit_sal,
    output reg val_sal
);

parameter K = 5;
parameter G0 = 23'h17;
parameter G1 = 23'h23;
parameter Q = 3;
parameter W = 8;

reg [W-1:0] pen;
reg [$clog2(K)-1:0] w;

wire [Q+3:0] r0s, r1s;
assign {r1s[2], r1s[1], r1s[0], r0s[2], r0s[1], r0s[0]} = {{G1[2], G1[1], G1[0]}, {G0[2], G0[1], G0[0]}};

reg [$clog2(K)-1:0] w_prev;

always @(posedge clk) begin
    if (rst) begin
        val_ent <= 0;
        pos_sal <= 0;
        ocupado <= 0;
        bit_sal <= 0;
        val_sal <= 0;
        w <= 0;
        pen <= K * 2 * (1 << Q) + 1;
    end else if (inicio) begin
        val_ent <= 0;
        pos_sal <= 0;
        ocupado <= 0;
        bit_sal <= 0;
        val_sal <= 0;
        w_prev <= w;
        w <= 0;
        pen <= K * 2 * (1 << Q) + 1;
    end else if (!ocupado && !bit_sal) begin
        // Calcula la métrica actual
        reg [W-1:0] metrica_actual;
        assign {r1s[Q+3], r0s[Q+3]} = {{G1[2], G1[1], G1[0]}, {G0[2], G0[1], G0[0]}};
        assign metrica_actual = r0s[Q+3] * w_prev + r1s[Q+3] * (w_prev + 1);

        // Actualiza el valor de la penúltima posición
        if (metrica_actual < val_ent) begin
            val_ent <= metrica_actual;
            pos_sal <= {pos_sal, 0};
            ocupado <= 1;
            bit_sal <= 0;
        end else if (metrica_actual == val_ent && pos_sal != 8'hFF) begin
            // Si la métrica actual es igual a la penúltima y no hemos alcanzado el límite de posiciones,
            // actualizamos la posición del bit saliente.
            pos_sal <= {pos_sal, 0};
        end

        // Actualiza el valor de w
        if (metrica_actual < val_ent) begin
            w <= w_prev;
        end else if (metrica_actual == val_ent && pos_sal != 8'hFF) begin
            w <= w_prev + 1;
        end

        // Verifica si hemos alcanzado el final de la trama.
        if (pos_sal == 8'hFF) begin
            ocupado <= 0;
            bit_sal <= 1;
            val_sal <= val_ent;
        end
    end
end

always @(posedge clk) begin
    if (rst || inicio) begin
        w <= 0;
    end else if (!ocupado && !bit_sal) begin
        // Actualiza el valor de la penúltima posición
        assign {r1s[Q+3], r0s[Q+3]} = {{G1[2], G1[1], G1[0]}, {G0[2], G0[1], G0[0]}};
        if (w < w_prev + K - 1) begin
            val_ent <= r0s[Q+3] * w + r1s[Q+3] * (w + 1);
        end else if (w == w_prev + K - 1 && pos_sal != 8'hFF) begin
            // Si hemos alcanzado el límite de posiciones, actualizamos la posición del bit saliente.
            pos_sal <= {pos_sal, 0};
        end
    end
end

endmodule
