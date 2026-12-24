module neurona #(
    parameter BX=8,
    parameter BW=8,
    parameter NLOG=8,
    parameter BM=16,
    localparam WA=BX+BW+NLOG+1
) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire primero,
    input wire ultimo,
    input wire [7:0] x,
    input wire [15:0] w,
    input wire [23:0] sesgo,
    output reg y,
    output reg val_sal
);
    reg [WA-1:0] acc;
    reg [BM-1:0] m0, desp;
    reg [7:0] t;
    reg [7:0] r;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            y <= 0;
            acc <= 0;
        end else begin
            // Etapa 1: x * w
            if (val & primero) begin
                acc <= sesgo + {8{x}} * w;
            end

            // Etapa 2: acumulador
            if (!ultimo) begin
                acc <= acc + {8{x}} * w;
            end

            // Etapa 3: acc * m0
            t <= (acc * m0) >> (desp - 1);

            // Etapa 4: desplazamiento de desp-1 bits
            r <= (t + 1) >> 1;

            // Etapa 5: redondeo y recorte
            if (ultimo) begin
                val_sal <= 1;
                y <= {r[7:0]};
            end else begin
                val_sal <= 0;
                y <= acc[WA-1:WA-BX];
            end
        end
    end
endmodule
