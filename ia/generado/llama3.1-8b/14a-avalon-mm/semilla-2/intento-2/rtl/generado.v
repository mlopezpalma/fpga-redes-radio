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
                    if (avs_write && avs_address == 3'b010)
                        div_restante[31:24] <= avs_writedata[31:24];
                    if (avs_write && avs_address == 3'b011)
                        div_restante[23:16] <= avs_writedata[31:24];
                    if (avs_write && avs_address == 3'b100)
                        div_restante[15:8] <= avs_writedata[31:24];
                    if (avs_write && avs_address == 3'b101)
                        div_restante[7:0] <= avs_writedata[31:24];

                    if (avs_read && avs_address == 3'b000)
                        begin
                            avs_waitrequest <= 'b1;
                            avs_readdata <= div_cociente;
                        end
                end

            3'b001:
                begin
                    if (avs_write && avs_address == 3'b010)
                        div_restante[23:16] <= avs_writedata[31:24];
                    if (avs_write && avs_address == 3'b011)
                        div_restante[15:8] <= avs_writedata[31:24];
                    if (avs_write && avs_address == 3'b100)
                        div_restante[7:0] <= avs_writedata[31:24];

                    if (avs_read && avs_address == 3'b001)
                        begin
                            avs_waitrequest <= 'b1;
                            avs_readdata <= div_cociente;
                        end
                end

            3'b010:
                begin
                    if (avs_write && avs_address == 3'b011)
                        div_restante[15:8] <= avs_writedata[31:24];
                    if (avs_write && avs_address == 3'b100)
                        div_restante[7:0] <= avs_writedata[31:24];

                    if (avs_read && avs_address == 3'b010)
                        begin
                            avs_waitrequest <= 'b1;
                            avs_readdata <= div_cociente;
                        end
                end

            3'b011:
                begin
                    if (avs_write && avs_address == 3'b100)
                        div_restante[7:0] <= avs_writedata[31:24];

                    if (avs_read && avs_address == 3'b011)
                        begin
                            avs_waitrequest <= 'b1;
                            avs_readdata <= div_cociente;
                        end
                end

            default:
                begin
                    if (div_terminado)
                        begin
                            avs_waitrequest <= 'b0;
                            avs_address <= 3'b000;
                            avs_readdata <= div_cociente;
                        end
                    else if (div_estado == 3'b010)
                        begin
                            avs_waitrequest <= 'b1;
                            avs_address <= 3'b100;
                            avs_readdata <= 'b0;
                        end
                    else if (div_estado == 3'b011)
                        begin
                            avs_waitrequest <= 'b1;
                            avs_address <= 3'b101;
                            avs_readdata <= 'b0;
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
endmodule
