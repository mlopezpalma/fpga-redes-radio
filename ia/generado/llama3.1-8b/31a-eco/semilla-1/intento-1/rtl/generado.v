// Módulo: eco #(parameter W = 16, AW = 12)
module eco #(parameter W = 16, AW = 12) (
    input clk,
    input rst,
    input [W-1:0] x,
    input d,
    input [W-2:0] g,
    output reg signed [W-1:0] y
);

// Registros
reg signed [W-1:0] q;
reg [AW-1:0] wp;

initial begin
    // Memoria a cero al arrancar
    for (int i = 0; i < 2**AW; i++) begin
        $readmemh("mem.txt", {q[i], wp[i]});
    end
end

always @(posedge clk) begin
    if (rst) begin
        // Reset: borrar el puntero de escritura
        wp <= 0;
    end else begin
        // Línea de retardo circular
        q <= sat(x + round(g * q[(wp - d) % (2**AW)]));
        
        // Memoria a cero al configurar
        if (!rst && wp == 0) begin
            for (int i = 0; i < 2**AW; i++) begin
                $write("%d ", {q[i], wp[i]});
            end
            $finish;
        end
        
        // Retardo de 2 ciclos entre la escritura y la lectura
        if (wp == (wp - d) % (2**AW)) begin
            y <= q;
        end
        
        // Puntero de escritura circular
        wp <= (wp + 1) % (2**AW);
    end
end

// Función para el redondeo al más cercano sumando 2^(W-2)
function signed [W-1:0] sat(input signed [W-1:0] x);
    if (x >= 0) begin
        return x + (1 << (W - 2));
    end else begin
        return x - (1 << (W - 2));
    end
end

endmodule
