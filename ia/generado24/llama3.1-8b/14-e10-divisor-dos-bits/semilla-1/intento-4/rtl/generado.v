module divisor_dos_bits(
    input  clk,
    input  rst,
    output [31:0] avs_address,
    output        avs_read,
    output        avs_write,
    output [31:0] avs_writedata,
    output [3:0]  avs_byteenable,
    output        avs_waitrequest,
    output [31:0] avs_readdata
);

reg [31:0] dividendo, divisor;
reg [31:0] cociente, resto;
reg [1:0]   estado;
reg         por_cero;

wire [2:0]  espera;

always @(posedge clk) begin
    if (rst) begin
        estado <= 0;
        por_cero <= 0;
        avs_address <= 32'd0;
        avs_read <= 1'b0;
        avs_write <= 1'b0;
        avs_writedata <= 32'd0;
        avs_byteenable <= 4'hF;
        avs_waitrequest <= 1'b0;
        avs_readdata <= 32'd0;
    end else begin
        case (estado)
            2: begin
                // Lectura de dividendo
                avs_address <= 3'd2;
                avs_read <= 1'b1;
                avs_byteenable <= 4'hF;
                espera <= 3'd2;
            end
            3: begin
                // Lectura de divisor
                avs_address <= 3'd3;
                avs_read <= 1'b1;
                avs_byteenable <= 4'hF;
                espera <= 3'd3;
            end
            default: begin
                if (avs_write) begin
                    case (avs_address)
                        2: begin
                            // Escritura de dividendo
                            dividendo <= avs_writedata & ~avs_byteenable;
                        end
                        3: begin
                            // Escritura de divisor
                            divisor <= avs_writedata & ~avs_byteenable;
                            cociente <= (dividendo >> 16) << 15;
                            resto <= dividendo & 65535;
                            estado <= 2;
                        end
                    endcase
                end else if (avs_read) begin
                    case (avs_address)
                        4: begin
                            // Lectura de cociente
                            avs_readdata <= cociente;
                        end
                        5: begin
                            // Lectura de resto
                            avs_readdata <= resto;
                        end
                    endcase
                end else if (!espera) begin
                    case (estado)
                        2: begin
                            // Dividendo >= divisor
                            estado <= 4;
                        end
                        3: begin
                            // Dividendo < divisor
                            estado <= 5;
                        end
                        default: begin
                            // Continuar con la división
                            if (cociente == 0) begin
                                por_cero <= 1'b1;
                            end else begin
                                cociente <= (cociente << 1) | (resto >> 15 & 1);
                                resto <= ((resto << 1) | (cociente >> 15 & 1)) & 65535;
                                estado <= 2;
                            end
                        endcase
                    end
                end
            endcase
        end
    end
end

always @(posedge clk) begin
    if (!rst) begin
        por_cero <= 0;
    end else begin
        case (estado)
            4: por_cero <= 1'b1;
            default: por_cero <= 1'b0;
        endcase
    end
end

assign avs_waitrequest = espera;

always @(posedge clk) begin
    if (rst) begin
        avs_address <= 32'd0;
        avs_read <= 1'b0;
        avs_write <= 1'b0;
        avs_writedata <= 32'd0;
        avs_byteenable <= 4'hF;
        espera <= 3'd2;
    end else begin
        case (estado)
            2: begin
                // Lectura de dividendo
                avs_address <= 3'd2;
                avs_read <= 1'b1;
                avs_byteenable <= 4'hF;
                espera <= 3'd2;
            end
            3: begin
                // Lectura de divisor
                avs_address <= 3'd3;
                avs_read <= 1'b1;
                avs_byteenable <= 4'hF;
                espera <= 3'd3;
            end
            default: begin
                if (avs_write) begin
                    case (avs_address)
                        2: begin
                            // Escritura de dividendo
                            avs_address <= 32'd0;
                        end
                        3: begin
                            // Escritura de divisor
                            avs_address <= 32'd0;
                        end
                    endcase
                end else if (avs_read) begin
                    case (avs_address)
                        4: begin
                            // Lectura de cociente
                            avs_readdata <= cociente;
                        end
                        5: begin
                            // Lectura de resto
                            avs_readdata <= resto;
                        end
                    endcase
                end else if (!espera) begin
                    case (estado)
                        2: begin
                            // Dividendo >= divisor
                            avs_address <= 32'd0;
                        end
                        3: begin
                            // Dividendo < divisor
                            avs_address <= 32'd0;
                        end
                        default: begin
                            // Continuar con la división
                            if (cociente == 0) begin
                                por_cero <= 1'b1;
                            end else begin
                                cociente <= (cociente << 1) | (resto >> 15 & 1);
                                resto <= ((resto << 1) | (cociente >> 15 & 1)) & 65535;
                                avs_address <= 32'd0;
                            end
                        endcase
                    end
                end
            endcase
        end
    end
end

endmodule
