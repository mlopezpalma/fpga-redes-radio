// MAC en Verilog-2005: la misma entidad y el mismo comportamiento ciclo a ciclo que rtl/mac.v (tres etapas: entrada, producto y acumulador).
module mac (
    input wire clk,
    input wire rst,
    input wire en,
    input wire clr,
    input wire signed [WA-1:0] a,
    input wire signed [WB-1:0] b,
    output reg signed [WACC-1:0] acc,
    output reg val
);

// Parámetros con los mismos valores por defecto que en VHDL
parameter WA = 16;   // bits de a (con signo)
parameter WB = 16;   // bits de b (con signo)
parameter WACC = 40; // bits del acumulador

reg signed [WA-1:0] ar;
reg signed [WB-1:0] br;
reg signed [(WA+WB)-1:0] p;
reg signed [WACC-1:0] s;

reg en1, clr1, en2, clr2; // Declaración de las señales reg

// Lectura de tabla de valores desde un fichero .hex
initial begin
    $readmemh("tabla.hex", a_val);
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        ar   <= '0;
        br   <= '0';
        en1  <= 1'b0;
        clr1 <= 1'b0;
        p    <= '0;
        en2  <= 1'b0;
        clr2 <= 1'b0;
        s    <= {WACC{1'b0}};
        val  <= 1'b0;
    end else begin
        // Etapa 1: registros de entrada
        ar   <= a;
        br   <= b;

        // Etapa 2: producto
        p    <= ar * br;

        // Etapa 3: acumulador
        if (rst == 1'b1) begin
            s <= {WACC{1'b0}};
        end else begin
            en1  <= (rst == 1'b1) ? 1'b0 : en;
            clr1 <= clr;

            // Acumulador
            if (en1 == 1'b1) begin
                if (clr1 == 1'b1) begin
                    s <= p;
                end else begin
                    s <= s + p;
                end
            end

            en2  <= (rst == 1'b1) ? 1'b0 : en1;
            clr2 <= clr1;

            // Val
            val <= (rst == 1'b1) ? 1'b0 : en2;
        end
    end
end

assign acc = s;

// Tabla de valores leída desde el fichero .hex
reg signed [WA-1:0] a_val;

endmodule
