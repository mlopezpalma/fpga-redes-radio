// Máquina de computación de dos productos escalares en un solo multiplicador.
module mac_doble(
    // Entradas:
    input clk,
    input rst,
    input [7:0] a,  // entrada del producto escalar (con signo)
    input val,      // válido
    input primero,  // el trío de entradas comienza en este ciclo
    input ultimo,   // y termina en este ciclo
    input [7:0] w1, // primer peso
    input [7:0] w2, // segundo peso

    // Salidas:
    output reg signed [35:0] sp,  // suma empaquetada (con signo)
    output reg signed [31:0] acc1, // acumulador de productos (con signo)
    output reg signed [31:0] acc2, // acumulador de productos (con signo)
    output reg signed [7:0] y1,   // salida del producto escalar (con signo)
    output reg signed [7:0] y2,   // salida del producto escalar (con signo),
    output val_sal  // válido
);

// Parámetros:
localparam NLOG = 10;  // logaritmo de la cantidad máxima de productos.
localparam G = 7;      // productos por grupo en el acumulador del DSP.
localparam WA = 16 + NLOG; // anchura de los acumuladores.

// Registros y contadores:
reg [35:0] p;          // suma empaquetada (con signo)
reg signed [31:0] s1, s2; // separados para la corrección del préstamo.
reg signed [31:0] acc1_reg, acc2_reg; // acumuladores (con signo).
reg signed [7:0] y1_reg, y2_reg; // salidas del producto escalar (con signo).
reg val_sal_reg;       // válido
reg [NLOG-1:0] cnt;

// Comportamiento:
always @(posedge clk)
begin
    if (rst)
        begin
            p <= 0;
            acc1_reg <= 0;
            acc2_reg <= 0;
            y1_reg <= 0;
            y2_reg <= 0;
            val_sal_reg <= 0;
        end
    else
        begin
            // Empaquetar los pesos en la suma.
            p <= (w1 << G) + w2;

            // Separar la suma empaquetada, con corrección del préstamo.
            s1 <= (p >> G) + ((p & ((1 << G) - 1)) >> (G-1));
            s2 <= p & ((1 << G) - 1);

            // Acumular los productos en grupos de G.
            if (cnt == NLOG)
                begin
                    acc1_reg <= acc1_reg + s1;
                    acc2_reg <= acc2_reg + s2;
                    cnt <= 0;
                end
            else
                cnt <= cnt + 1;

            // Salidas del producto escalar.
            case (G)
                7: begin
                        y1_reg <= requant(acc1_reg, G, 1'b0);
                        y2_reg <= requant(acc2_reg, G, 1'b0);
                    end
                default: begin
                        if (acc1_reg >= 0) begin
                            y1_reg <= acc1_reg;
                            y2_reg <= acc2_reg;
                        end else begin
                            y1_reg <= -acc1_reg;
                            y2_reg <= -acc2_reg;
                        end
                    end
            endcase

            // Validar la salida.
            if (cnt == NLOG)
                val_sal_reg <= 1;
            else
                val_sal_reg <= 0;

        end
end

// Requantización:
function integer requant(input signed [31:0] acc, input integer desp);
    begin
        case (desp)
            0: begin
                    requant = {acc[31], acc[30:24]};
                end
            default: begin
                    requant = $signed(acc + {(1 << (desp-1))});
                    requant = (requant >> desp);
                end
        endcase

    end
endfunction

// Salidas del módulo:
assign sp = p;
assign acc1 = acc1_reg;
assign acc2 = acc2_reg;
assign y1 = y1_reg;
assign y2 = y2_reg;

endmodule
