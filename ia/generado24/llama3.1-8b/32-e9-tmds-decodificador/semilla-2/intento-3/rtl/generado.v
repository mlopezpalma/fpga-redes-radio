module tmds_dec (
    input clk,
    input rst,
    input [9:0] q,
    output reg de,
    output reg [1:0] c,
    output reg [7:0] d
);

// Registros para almacenar los datos registrados
reg signed [7:0] d_reg;
reg signed [1:0] c_reg;

always @(posedge clk) begin
    // Actualizar los registros con un ciclo de retraso
    if (rst) begin
        de <= 1'b0;
        c <= 2'b00;
        d <= 8'b00000000;
        d_reg <= 8'b00000000;
        c_reg <= 2'b00;
    end else begin
        // Actualizar los registros con un ciclo de retraso
        d_reg <= q[7:0];
        c_reg <= q[1:0];
    end

    // Actualizar el puerto de salida
    case (q)
        // Control 1
        4'b0000: begin
            de <= 1'b0;
            c <= c_reg;
            d <= d_reg;
        end

        // Control 2
        4'b0001: begin
            de <= 1'b1;
            d <= d_reg; // Pasar los cuatro bytes de datos sin cambios
        end

        // Control 3
        4'b0010: begin
            de <= 1'b0;
            c <= c_reg;
            d <= d_reg;
        end

        // Control 4
        4'b0011: begin
            de <= 1'b0;
            c <= c_reg;
            d <= d_reg;
        end

        default: begin
            de <= 1'b1;
            d <= d_reg; // Pasar los cuatro bytes de datos sin cambios
        end
    endcase

end

endmodule
