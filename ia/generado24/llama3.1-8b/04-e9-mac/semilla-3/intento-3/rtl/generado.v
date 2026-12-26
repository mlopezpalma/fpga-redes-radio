module mac #(parameter W = 16, G = 8, FO = 15)(input clk, rst,
                                             input signed [W-1:0] a, b,
                                             output reg signed [2*W+G-1:0] y,
                                             output reg desb,
                                             output reg signed [W-1:0] val_sal);

reg signed [W-1:0] acum;
reg signed [W-1:0] producto;

reg [1:0] estado; // estado de la máquina de estados

reg val_reg, ult_reg; // variables registradas para almacenar el valor de las señales

always @(posedge clk) begin
    if (rst == 1'b1) begin
        acum <= 0;
        producto <= 0;
        estado <= 2'h0;
        val_reg <= 0;
        ult_reg <= 0;
    end else begin
        case (estado)
            2'h00: // inicializado, esperando producto
                if (val_reg == 1'b1) begin
                    producto <= a * b + (1 << (2*(W-1)-FO)) - 1 + (((a * b) >> (2*(W-1)-FO)) & 1);
                    acum <= acum + producto;
                    y <= acum;
                    estado <= 2'h01; // producto procesado, esperando ult
                end
            2'h01: // producto procesado, esperando ult
                if (ult_reg == 1'b1) begin
                    desb <= (acum > (1 << (W-1)) || acum < -(1 << (W-1)));
                    val_sal <= (acum > (1 << (W-1)) || acum < -(1 << (W-1)));
                    y <= ({(acum >> (2*(W-1)-FO)), (acum >> (2*(W-1)-FO-1))} << 1) + ((acum[2*(W-1)-FO+1] & 1'b1) ? 1 : 0);
                    acum <= 0;
                    estado <= 2'h00; // inicializado, esperando producto
                end
        endcase

        val_reg <= val;
        ult_reg <= ult;
    end
end

endmodule
