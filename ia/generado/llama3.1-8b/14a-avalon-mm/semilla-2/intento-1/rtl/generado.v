module divisor_avalon(
    input clk,
    input rst,

    output logic [2:0] avs_address,
    output logic avs_read,
    output logic avs_write,
    output logic [31:0] avs_writedata,
    output logic [3:0] avs_byteenable,
    output logic avs_waitrequest,
    input  logic [31:0] avs_readdata
);

logic div_estado;
logic div_terminado;
logic [31:0] div_cociente, div_restante;

parameter W = 32;

always_ff @(posedge clk)
begin
    if (rst)
        begin
            div_estado <= 'b0;
            div_terminado <= 'b0;
            div_cociente <= 'b0;
            div_restante <= 'b0;
        end
    else
        case (div_estado)
            3'b000:
                begin
                    avs_waitrequest <= 1'b0;
                    avs_address <= 3'b010;
                    avs_read <= 1'b0;
                    avs_write <= 1'b1;
                    avs_writedata <= div_restante[31:24];
                    avs_byteenable <= 4'b1000;
                end
            3'b001:
                begin
                    avs_waitrequest <= 1'b0;
                    avs_address <= 3'b011;
                    avs_read <= 1'b0;
                    avs_write <= 1'b1;
                    avs_writedata <= div_restante[23:16];
                    avs_byteenable <= 4'b0100;
                end
            3'b010:
                begin
                    avs_waitrequest <= 1'b0;
                    avs_address <= 3'b100;
                    avs_read <= 1'b0;
                    avs_write <= 1'b1;
                    avs_writedata <= div_restante[15:8];
                    avs_byteenable <= 4'b0010;
                end
            3'b011:
                begin
                    avs_waitrequest <= 1'b0;
                    avs_address <= 3'b101;
                    avs_read <= 1'b0;
                    avs_write <= 1'b1;
                    avs_writedata <= div_restante[7:0];
                    avs_byteenable <= 4'b0001;
                end
            default:
                begin
                    if (div_terminado)
                        begin
                            avs_waitrequest <= 1'b0;
                            avs_address <= 3'b000;
                            avs_read <= 1'b1;
                            avs_write <= 1'b0;
                            avs_writedata <= div_cociente;
                            avs_byteenable <= 4'b1111;
                        end
                    else if (div_estado == 3'b010)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b100;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b011)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b101;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b100)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b110;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b101)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b111;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                end
        endcase

    if (rst)
        begin
            div_estado <= 3'b000;
            div_terminado <= 'b0;
            div_cociente <= 'b0;
            div_restante <= 'b0;
        end
    else
        case (div_estado)
            3'b000:
                begin
                    if (avs_write)
                        begin
                            div_restante[31:24] <= avs_writedata[31:24];
                            div_restante[23:16] <= avs_writedata[23:16];
                            div_restante[15:8] <= avs_writedata[15:8];
                            div_restante[7:0] <= avs_writedata[7:0];
                        end
                    else if (avs_read)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b000;
                            avs_read <= 1'b1;
                            avs_write <= 1'b0;
                            avs_writedata <= div_cociente;
                            avs_byteenable <= 4'b1111;
                        end
                end

            3'b001:
                begin
                    if (avs_write)
                        begin
                            div_restante[23:16] <= avs_writedata[31:24];
                            div_restante[15:8] <= avs_writedata[23:16];
                            div_restante[7:0] <= avs_writedata[15:8];
                        end
                    else if (avs_read)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b001;
                            avs_read <= 1'b1;
                            avs_write <= 1'b0;
                            avs_writedata <= div_cociente;
                            avs_byteenable <= 4'b1111;
                        end
                end

            3'b010:
                begin
                    if (avs_write)
                        begin
                            div_restante[15:8] <= avs_writedata[31:24];
                            div_restante[7:0] <= avs_writedata[23:16];
                        end
                    else if (avs_read)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b010;
                            avs_read <= 1'b1;
                            avs_write <= 1'b0;
                            avs_writedata <= div_cociente;
                            avs_byteenable <= 4'b1111;
                        end
                end

            3'b011:
                begin
                    if (avs_write)
                        begin
                            div_restante[7:0] <= avs_writedata[31:24];
                        end
                    else if (avs_read)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b011;
                            avs_read <= 1'b1;
                            avs_write <= 1'b0;
                            avs_writedata <= div_cociente;
                            avs_byteenable <= 4'b1111;
                        end
                end

            default:
                begin
                    if (div_terminado)
                        begin
                            avs_waitrequest <= 1'b0;
                            avs_address <= 3'b000;
                            avs_read <= 1'b1;
                            avs_write <= 1'b0;
                            avs_writedata <= div_cociente;
                            avs_byteenable <= 4'b1111;
                        end
                    else if (div_estado == 3'b010)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b100;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b011)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b101;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b100)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b110;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b101)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b111;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                end

        endcase

    if (rst)
        begin
            div_estado <= 3'b000;
            div_terminado <= 'b0;
            div_cociente <= 'b0;
            div_restante <= 'b0;
        end
    else
        case (div_estado)
            3'b010:
                begin
                    if (avs_write)
                        begin
                            div_restante[7:0] <= avs_writedata[31:24];
                        end
                    else if (avs_read)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b010;
                            avs_read <= 1'b1;
                            avs_write <= 1'b0;
                            avs_writedata <= div_cociente;
                            avs_byteenable <= 4'b1111;
                        end
                end

            default:
                begin
                    if (div_estado == 3'b010)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b100;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b011)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b101;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b100)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b110;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b101)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b111;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                end

        endcase

    if (rst)
        begin
            div_estado <= 3'b000;
            div_terminado <= 'b0;
            div_cociente <= 'b0;
            div_restante <= 'b0;
        end
    else
        case (div_estado)
            3'b001:
                begin
                    if (avs_write)
                        begin
                            div_restante[31:24] <= avs_writedata[23:16];
                            div_restante[15:8] <= avs_writedata[7:0];
                        end
                    else if (avs_read)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b001;
                            avs_read <= 1'b1;
                            avs_write <= 1'b0;
                            avs_writedata <= div_cociente;
                            avs_byteenable <= 4'b1111;
                        end
                end

            default:
                begin
                    if (div_estado == 3'b001)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b010;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b011)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b101;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b100)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b110;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b101)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b111;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                end

        endcase

    if (rst)
        begin
            div_estado <= 3'b000;
            div_terminado <= 'b0;
            div_cociente <= 'b0;
            div_restante <= 'b0;
        end
    else
        case (div_estado)
            default:
                begin
                    if (div_estado == 3'b011)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b101;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b100)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b110;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                    else if (div_estado == 3'b101)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b111;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                end

        endcase

    if (rst)
        begin
            div_estado <= 3'b000;
            div_terminado <= 'b0;
            div_cociente <= 'b0;
            div_restante <= 'b0;
        end
    else
        case (div_estado)
            default:
                begin
                    if (div_estado == 3'b101)
                        begin
                            avs_waitrequest <= 1'b1;
                            avs_address <= 3'b111;
                            avs_read <= 1'b0;
                            avs_write <= 1'b0;
                            avs_writedata <= 'b0;
                            avs_byteenable <= 4'b0000;
                        end
                end

        endcase

    if (rst)
        begin
            div_estado <= 3'b000;
            div_terminado <= 'b0;
            div_cociente <= 'b0;
            div_restante <= 'b0;
        end
    else
        case (div_estado)
            default:
                begin
                    if (div_estado == 3'b000)
                        begin
                            avs_waitrequest <= 1'b0;
                            avs_address <= 3'b000;
                            avs_read <= 1'b1;
                            avs_write <= 1'b0;
                            avs_writedata <= div_cociente;
                            avs_byteenable <= 4'b1111;
                        end
                end

        endcase

endmodule
