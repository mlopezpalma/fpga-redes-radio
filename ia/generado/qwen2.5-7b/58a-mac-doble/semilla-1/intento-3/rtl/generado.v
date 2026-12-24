module mac_doble #(
    parameter NLOG = 10,
    parameter G   = 7,
    parameter WA  = 16 + NLOG
) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire primero,
    input wire ultimo,
    input wire [7:0] a,
    input wire [26:0] w1w2, // k = w1·2^18 + w2
    output reg y1,
    output reg y2,
    output reg [WA-1:0] acc1,
    output reg [WA-1:0] acc2
);
    localparam D = 18; // desplazamiento de w1 dentro de la palabra empaquetada

    wire [35:0] k;
    assign k = {w1w2[D+7:D], w1w2[D-1:0]}; // separa k en S2 y k[35:18]

    reg [36:0] p; // 36 bits para el producto
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            acc1 <= 0;
            acc2 <= 0;
            p <= 0;
        end else if (val & !primero & !ultimo) begin
            // Calcular k·a
            reg [35:0] pa;
            assign pa = {p[D+7:D], p[D-1:0]} * a; // separa p en S2 y p[35:18]
            
            // Acumular en grupos de G productos
            if (p[36]) begin // Si la parte alta es 1, se ha desbordado
                acc1 <= acc1 + {pa[D+7:D], pa[D-1:0]}; // S2
                acc2 <= acc2 + p >> D; // S1 + S2
            end else begin
                acc1 <= acc1 + (p >> D) + {pa[D+7:D], pa[D-1:0]}[D]; // S1 + S2
                acc2 <= acc2 + {pa[D+7:D], pa[D-1:0]}; // S2
            end
        end else if (ultimo) begin
            // Requantizar y saturar
            reg [WA-1:0] r1, r2;
            assign r1 = (acc1 + ((1 << (G - 1)) >> D)) >> G; // requant y1
            assign r2 = (acc2 + ((1 << (G - 1)) >> D)) >> G; // requant y2
            
            if (r1 < -128) begin
                y1 <= -128;
            end else if (r1 > 127) begin
                y1 <= 127;
            end else begin
                y1 <= r1;
            end

            if (r2 < -128) begin
                y2 <= -128;
            end else if (r2 > 127) begin
                y2 <= 127;
            end else begin
                y2 <= r2;
            end
        end
    end
endmodule
