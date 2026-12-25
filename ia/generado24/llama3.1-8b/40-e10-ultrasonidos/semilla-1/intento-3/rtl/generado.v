module ultrasonidos #(parameter T_DISP = 270, PERIODO = 1620000, TMAX = 675000, M = 6659, S = 20) (
    input clk,
    input rst,
    input disparo,
    output reg echo,
    output reg val_sal,
    output reg [15:0] dist_mm
);

reg [31:0] cuenta;
reg [1:0] estado;

always @(posedge clk)
begin
    if (rst == 1)
        begin
            echo <= 0;
            val_sal <= 0;
            cuenta <= 0;
            estado <= 2'b00;
            dist_mm <= 16'd0; // Inicializar la salida a cero
        end
    else
        case (estado)
            2'b00:
                begin
                    if (disparo == 1)
                        begin
                            cuenta <= 0;
                            echo <= 1;
                            estado <= 2'b01;
                        end
                end
            2'b01:
                begin
                    if (cuenta >= T_DISP && cuenta < PERIODO)
                        begin
                            echo <= 1;
                            cuenta <= cuenta + 1;
                        end
                    else if (cuenta == PERIODO || cuenta > PERIODO)
                        begin
                            echo <= 0;
                            estado <= 2'b10;
                        end
                end
            2'b10:
                begin
                    if (echo == 1 && cuenta < TMAX)
                        begin
                            dist_mm <= ((cuenta * M) >> S);
                            val_sal <= 1;
                        end
                    else if (cuenta >= TMAX || echo != 1)
                        begin
                            echo <= 0;
                            estado <= 2'b00;
                        end
                end
        endcase
end

always @(posedge clk)
begin
    if (rst == 1)
        cuenta <= 0;
    else
        if (echo == 1 && estado == 2'b10)
            cuenta <= cuenta + 1;
end

endmodule
