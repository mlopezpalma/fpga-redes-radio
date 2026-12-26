module mac_seg (
    input clk,
    input rst,
    input [7:0] a,  // entrada a (con signo)
    input [7:0] w1, w2,  // pesos w1 y w2 (con signo)
    input [4:0] desp,  // desplazamiento
    output reg relu,  // salida de la función ReLU
    output reg [7:0] y1, y2,  // salidas de los dos productos escalares
    output reg [15:0] acc1, acc2,  // acumuladores anchos
    output reg val_sal  // valor de salida (con signo)
);

// Definimos las constantes
parameter NLOG = 10;
parameter G = 7;
parameter WA = 16 + NLOG;

// Definimos los registros internos
reg [17:0] P;  // suma empaquetada del producto escalar
reg [WA-1:0] acc1_reg, acc2_reg;  // acumuladores anchos (antes de la requantización)
reg [7:0] r1, r2;  // resultados de la requantización

// Inicializamos los registros internos en el reset
initial begin
    rst <= 1;
end

always @(posedge clk) begin
    if (rst) begin
        // en el reset, ponemos los acumuladores anchos a cero
        acc1_reg <= 0;
        acc2_reg <= 0;
    end else begin
        // actualizamos los acumuladores anchos
        acc1_reg <= {acc1_reg[WA-2:0], acc1};
        acc2_reg <= {acc2_reg[WA-2:0], acc2};

        // calculamos la suma empaquetada del producto escalar
        P <= (w1 * a) << D + w2;

        // separamos la suma empaquetada en S1 y S2
        reg [17:0] s1, s2;
        begin
            s1 = P >> D;
            s2 = P & ((1 << D) - 1);
            if (s2 >= (1 << D)) begin
                s2 -= (1 << D);
                s1 += s2 >> (D-1);
            end
        end

        // calculamos los acumuladores anchos
        acc1 <= acc1_reg + s1;
        acc2 <= acc2_reg + s2;

        // requantizamos los acumuladores anchos
        r1 <= requant(acc1, desp, relu);
        r2 <= requant(acc2, desp, relu);

        // actualizamos las salidas
        y1 <= r1;
        y2 <= r2;
    end
end

// función ReLU
function reg max (reg a, reg b);
begin
    if (a > b) begin
        max = a;
    end else begin
        max = b;
    end
end

// función requant
function reg requant (reg acc, reg d, reg relu);
begin
    r <= (acc + ((1 << (d-1)) if d else 0)) >> d;
    r <= min(max(r, -128), 127);
    if (relu) begin
        requant = max(r, 0);
    end else begin
        requant = r;
    end
end

// Definimos las entradas y salidas del módulo
input clk;
input rst;

input [7:0] a; // entrada a (con signo)
input [7:0] w1, w2; // pesos w1 y w2 (con signo)

output reg relu; // salida de la función ReLU
output reg [7:0] y1, y2; // salidas de los dos productos escalares
output reg [15:0] acc1, acc2; // acumuladores anchos
output reg val_sal; // valor de salida (con signo)

// Definimos las constantes
parameter D = 18; // desplazamiento de w1 dentro de la palabra empaquetada

endmodule
