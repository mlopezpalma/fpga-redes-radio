// MÁQUINA DE PRODUCTOS ESCALARES (MAC) CON 48 BITS
module mac(
    input   clk,
    input   rst,  // sincrono, activo alto
    input   en,   // entrada de dato: 1 si a y b son validos
    input   clr,  // carga nuevo producto si clr es 1
    input signed [A-1:0] a,  // A bits: signado
    input signed [B-1:0] b,  // B bits: signado
    output reg signed [WACC-1:0] acc,  // WACC bits: signado
    output reg val              // validez de la salida en el ciclo correspondiente a cada entrada
);
    parameter WA = 18;   // ancho de los registros de a y b
    parameter WB = 18;   // ancho de los registros de a y b
    parameter WACC = 48; // ancho del acumulador

    reg signed [WA-1:0] r_a, r_b;  // registros de a y b
    reg signed [WA+WB-1:0] p;      // registro del producto
    reg signed [WACC-1:0] acc_reg; // acumulador con valor actualizado

    always @ (posedge clk) begin
        if (rst)
            r_a <= 0, r_b <= 0, p <= 0;
        else begin
            if (en && clr)
                p <= a * b;
            else
                p <= p;

            reg signed [WA+WB-1:0] suma;
            case ({clr, en})
                2'b00: acc_reg <= p;
                default: begin
                    if (p < (1 << WA+WB))
                        suma = p[WA-1:0] + r_a * b;
                    else
                        suma = (p[WA-1:0] + r_a * b) >> WA;
                    acc_reg <= {suma, p[WA+WB-1:WA]};
                end
            endcase
        end
    end

    always @ (posedge clk) begin
        if (rst)
            val <= 0;
        else
            val <= en;
    end

    assign acc = acc_reg;

endmodule
