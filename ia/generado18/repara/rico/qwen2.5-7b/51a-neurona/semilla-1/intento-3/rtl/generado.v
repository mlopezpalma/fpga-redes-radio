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
            m0 <= -32768; // Inicializar m0 con valor válido
            desp <= 18;   // Inicializar desp con valor válido
        end else if (val & primero) begin
            acc <= sesgo + {8{x}} * w;
            y <= acc[WA-1:WA-BX];
            val_sal <= 0;
        end else if (!ultimo) begin
            acc <= acc + {8{x}} * w;
        end else begin // Ultimo flanco
            t <= (acc * m0) >> (desp - 1);
            r <= (t + 1) >> 1;
            y <= {r[7:0]};
            val_sal <= 1;
        end
    end
endmodule
