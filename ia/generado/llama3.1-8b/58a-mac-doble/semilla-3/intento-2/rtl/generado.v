module mac_doble(
    input logic clk, rst,
    input logic [7:0] a, w1, w2,
    input logic val, primero, ultimo,
    output logic [31:0] y1, y2,
    output logic [WA-1:0] acc1, acc2
);

parameter NLOG = 10;
parameter G = 7;
parameter WA = 16 + NLOG;

logic signed [35:0] sp;
logic cg3;
logic val_sal;

logic [27:0] k; // Declaración de la variable 'k' como registro

dsp48e2 dsp(
    .clk(clk),
    .rst(rst),
    .a({{24{a[7]}}, a}),
    .b(k), // Utilización de la variable 'k'
    .c(),
    .p(sp)
);

logic signed [35:0] P;

always_ff @(posedge clk) begin
    if (rst) begin
        val_sal <= 1'b0;
        k <= 'b0; // Inicializar la variable 'k' a cero cuando se reinicia el reloj
        P <= 'b0; // Inicializar la variable 'P' a cero cuando se reinicia el reloj
    end else begin
        if (val && primero) begin
            cg3 <= 1'b0;
        end
        if (val && ultimo) begin
            cg3 <= 1'b1;
            val_sal <= 1'b1;
        end

        // Calculo de la palabra empaquetada 'k'
        if (val) begin
            k = {w2, w1 << 18};
            P = k * a; // Multiplicación de la palabra empaquetada por el vector de entrada
        end else begin
            k <= 'b0;
            P <= 'b0;
        end
    end
end

always_ff @(posedge clk) begin
    if (rst) begin
        acc1 <= 'b0;
        acc2 <= 'b0;
    end else begin
        if (val && primero) begin
            // grupo lleno: suma a los dos acumuladores
            logic [35:0] s1, s2;

            {s1, s2} = separa(P);
            acc1 <= acc1 + s1;
            acc2 <= acc2 + s2;
        end else if (val && ultimo) begin
            // grupo vacío: suma a los dos acumuladores con val_sal
            logic [35:0] s1, s2;

            {s1, s2} = separa(P);
            acc1 <= acc1 + s1;
            acc2 <= acc2 + s2;
        end else if (cg3) begin
            // grupo vacío con val_sal: suma a los dos acumuladores
            logic [35:0] s1, s2;

            {s1, s2} = separa(P);
            acc1 <= acc1 + s1;
            acc2 <= acc2 + s2;
        end
    end
end

always_comb begin
    // requantización al final del producto escalar
    logic [31:0] r1, r2;

    if (val && último) begin
        r1 = requant(acc1[WA-1:0], desp, relu);
        r2 = requant(acc2[WA-1:0], desp, relu);
    end else begin
        r1 = 'b0;
        r2 = 'b0;
    end

    y1 <= {r1[7], r1};
    y2 <= {r2[7], r2};
end

function logic [35:0] separa(logic [35:0] p);
    logic [18-1:0] s2;

    s2 = p & ((1 << 18) - 1);
    s2 = s2 - (1 << 18) if (s2 >> 17) else s2;
    return {p[35:19], s2};
end

function logic [31:0] requant(logic [WA-1:0] acc, logic desp, logic relu);
    logic [dusp-1:0] r;

    if (desp == 0) begin
        r = acc >> desp;
    end else begin
        r = (acc + ((1 << (desp - 1)) if (desp != 0) else 'b0)) >> desp;
    end

    return {r[7], r} if (!relu) else max(r, 0);
end

endmodule
