module fir_ts(
    input  wire clk,
    input  wire rst,
    input  wire [WX-1:0] x,
    input  wire x_val,
    output reg [WO-1:0] y,
    output reg y_val
);

// Parámetros
parameter N = 41;
parameter WX = 16;
parameter WC = 18;
parameter FRAC = 17;
parameter WA = 34;
parameter WO = 16;
parameter SIMETRICO = 1;
parameter COEF = "fir_coef.hex";

// Registro de entrada
reg [WC-1:0] x_reg;

// Productos registrados compartidos
reg signed [WA-1:0] prod[N/2-1:0];

// Sumas parciales
reg signed [WA-1:0] sum[N/2-1:0];

// Redondeo y saturación
reg signed [WO-1:0] y_reg;

// Coeficientes cargados en un registro
reg signed [WC-1:0] coef[N/2-1:0];

initial
begin
    // Cargar coeficientes desde archivo COEF
    reg [31:0] addr;
    for (int i = N/2-1; i >= 0; i--)
    begin
        addr = i*WC+WC-1;
        coef[i] = $signed($readmemh(COEF, addr));
    end
end

always @(posedge clk)
begin
    if (rst)
    begin
        x_reg <= 0;
        for (int i = N/2-1; i >= 0; i--)
        begin
            prod[i] <= 0;
            sum[i] <= 0;
        end
        y_val <= 0;
        y <= 0;
    end
    else if (x_val)
    begin
        x_reg <= x;

        // Calculo de los productos registrados compartidos
        for (int i = N/2-1; i >= 0; i--)
        begin
            prod[i] <= ((x_reg * coef[i]) >>> FRAC) + prod[i];
        end

        // Avanzar sumas parciales con validez de los productos
        for (int i = N/2-1; i >= 0; i--)
        begin
            if (prod[i][WA-1])
            begin
                sum[i] <= sum[i] + prod[i];
            end
        end

        // Redondeo y saturación
        y_reg <= ((sum[N/2-1] >>> FRAC) + 2^(FRAC-1)) >>> 1;

        // Actualizar salida
        if (y_reg[WO-1])
        begin
            y <= y_reg;
            y_val <= 1;
        end
    end
end

endmodule
