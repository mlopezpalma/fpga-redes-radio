// Máximo valor de la suma
localparam MAX_SUM = (1 << 8);

module neurona_pot2(
    input  clk,
    input  rst_n, // Reset síncrono activo a nivel bajo
    input  val,
    input  primero,
    input  ultimo,
    input  [BX-1:0] x,
    input  signed [BW-1:0] w,
    input  signed [WA-1:0] sesgo,
    input  [5:0] desp,
    output reg [BX-1:0] y,
    output reg val_sal
);

// Parámetros del módulo
parameter BX = 8;
parameter BW = 8;
parameter WA = BX + BW + 8 + 1; // NLOG es 8 en este caso
parameter NLOG = 8;

// Registros de estado
reg [WA-1:0] b;
reg [BW-1:0] sum;
reg signed [BX-1:0] t; // Declaración de la variable 't' como reg

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        b <= 0;
        sum <= 0;
        t <= 0;
    end else if (val && primero) begin
        b <= sesgo;
        sum <= 0;
        t <= 0;
    end else if (ultimo) begin
        val_sal <= 1'b1;
    end else begin
        val_sal <= 1'b0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n || !val) begin
        y <= 0;
    end else if (primero) begin
        // Primera etapa: suma de los productos
        sum <= w * x[0];
    end else if (sum < MAX_SUM) begin
        // Etapas posteriores: suma de los productos
        sum <= sum + w * x[BX-1]; // en = BX - 1
    end else begin
        // Suma completa, calcular producto final y salida
        val_sal <= 1'b1;
        b <= sesgo + sum;
        y <= $signed(b) >> (desp - 1);
    end
end

// Etapa de requantización
assign acc = b + sum;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n || !val) begin
        // t <= 0; No es necesario, ya se inicializa en el always anterior
    end else if (primero) begin
        // Primera etapa: suma de los productos
        t <= $signed(acc >> (desp - 1));
    end else if (t < MAX_SUM) begin
        // Etapas posteriores: requantización
        t <= t + acc[BX-1] >> (desp - 1); // en = BX - 1
    end else begin
        // Requantización completa, calcular salida final
        y <= min(max(($signed(t + 1) >> 1), 0), (1 << BX) - 1);
    end
end

// Limites de los registros
parameter en = BX - 1;

endmodule
