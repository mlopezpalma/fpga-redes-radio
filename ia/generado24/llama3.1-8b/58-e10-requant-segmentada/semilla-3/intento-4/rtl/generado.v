module mac_seg (
    input clk,
    input rst,
    input [7:0] a_in,  // entrada a (con signo)
    input [7:0] w1_in, w2_in,  // pesos w1 y w2 (con signo)
    input [4:0] desp,  // desplazamiento
    output reg relu_out,  // salida de la función ReLU
    output reg [7:0] y1_out, y2_out,  // salidas de los dos productos escalares
    output reg [15:0] acc1_out, acc2_out,  // acumuladores anchos
    output reg val_sal_out  // valor de salida (con signo)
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
        acc1_reg <= {acc1_reg[WA-2:0], acc1_out};
        acc2_reg <= {acc2_reg[WA-2:0], acc2_out};

        // calculamos la suma empaquetada del producto escalar
        P <= (w1_in * a_in) << D + w2_in;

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
        acc1_out <= acc1_reg + s1;
        acc2_out <= acc2_reg + s2;

        // requantizamos los acumuladores anchos
        r1 <= $signed({acc1_out[7:0], 8'b0}) >> desp;
        r2 <= $signed({acc2_out[7:0], 8'b0}) >> desp;

        // actualizamos las salidas
        y1_out <= $signed(r1);
        y2_out <= $signed(r2);

        relu_out <= ($signed(r1) > 0 && $signed(r2) > 0);
    end
end

// Definimos las entradas y salidas del módulo
input clk;
input rst;

input [7:0] a_in; // entrada a (con signo)
input [7:0] w1_in, w2_in; // pesos w1 y w2 (con signo)

output reg relu_out; // salida de la función ReLU
output reg [7:0] y1_out; // salida del primer producto escalar
output reg [7:0] y2_out; // salida del segundo producto escalar
output reg [15:0] acc1_out; // acumulador ancho 1
output reg [15:0] acc2_out; // acumulador ancho 2
output reg val_sal_out; // valor de salida (con signo)

// Definimos las constantes
parameter D = 18; // desplazamiento de w1 dentro de la palabra empaquetada

endmodule
