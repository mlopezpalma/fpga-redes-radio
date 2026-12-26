module udp_tx_suma(
    input  wire clk,
    input  wire rst,
    output reg escribir,
    output reg dir,
    output reg dato,
    output reg envia,
    output reg ocupado,
    output wire txd,
    output wire tx_en,

    input  wire [7:0] MAC_DST,
    input  wire [7:0] MAC_SRC,
    input  wire [31:0] IP_SRC,
    input  wire [31:0] IP_DST,
    input  wire [15:0] PUERTO_SRC,
    input  wire [15:0] PUERTO_DST,
    input  wire [7:0] TTL,

    output reg [31:0] LONG
);

reg [31:0] suma;
reg [31:0] carga;

always @(posedge clk) begin
    if (rst) begin
        ocupado <= 1'b0;
        envia <= 1'b0;
        escribir <= 1'b0;
        dir <= 2'd0;
        dato <= 32'd0;

        suma <= 32'd0;
    end
    else begin
        if (envia) begin
            envia <= 1'b0;
            tx_en <= 1'b0;
            txd <= 16'hFFFF;
        end
        else begin
            if (escribir) begin
                escribir <= 1'b0;

                case (dir)
                    2'd0: dato <= MAC_DST;
                    2'd1: dato <= MAC_SRC;
                    2'd2: dato <= IP_SRC;
                    2'd3: dato <= IP_DST;
                    2'd4: dato <= PUERTO_SRC;
                    2'd5: dato <= PUERTO_DST;
                    2'd6: dato <= TTL;
                    default: dato <= 32'd0;
                endcase

                if (dir == 2'd7) begin
                    ocupado <= 1'b1;

                    carga <= dato + suma;
                end
            end
        end
    end
end

reg [15:0] pseudo_cabecera;
reg [15:0] cabecera_udp;

always @(posedge clk) begin
    if (rst) begin
        pseudo_cabecera <= 16'd0;
        cabecera_udp <= 16'd0;
    end
    else begin
        case (dir)
            2'd0: pseudo_cabecera <= {16'h45dc, {8{1'b1}}};
            2'd1: pseudo_cabecera <= {16'h200, MAC_SRC[7:0]};
            2'd2: pseudo_cabecera <= {16'h40, IP_SRC[31:16]};
            2'd3: pseudo_cabecera <= {16'h80, IP_SRC[15:0]};
            2'd4: pseudo_cabecera <= PUERTO_SRC;
            default: pseudo_cabecera <= 16'd0;
        endcase

        case (dir)
            2'd5: cabecera_udp <= PUERTO_DST;
            default: cabecera_udp <= 16'd0;
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        suma <= 32'd0;
    end
    else begin
        case (dir)
            2'd7: begin
                suma <= carga + pseudo_cabecera + cabecera_udp;
            end
            default: suma <= 32'd0;
        endcase
    end
end

reg [1:0] estado;

always @(posedge clk) begin
    if (rst) begin
        tx_en <= 1'b0;
        txd <= 16'h0000;
        envia <= 1'b0;
        ocupado <= 1'b0;
        estado <= 2'd0;
    end
    else begin
        case (estado)
            2'd0: begin
                if (envia) begin
                    tx_en <= 1'b0;
                    txd <= 16'hFFFF;
                end
                else begin
                    if (escribir) begin
                        escribir <= 1'b0;

                        case (dir)
                            2'd0: dato <= MAC_DST;
                            2'd1: dato <= MAC_SRC;
                            2'd2: dato <= IP_SRC;
                            2'd3: dato <= IP_DST;
                            2'd4: dato <= PUERTO_SRC;
                            2'd5: dato <= PUERTO_DST;
                            2'd6: dato <= TTL;
                            default: dato <= 32'd0;
                        endcase

                        if (dir == 2'd7) begin
                            ocupado <= 1'b1;

                            carga <= dato + suma;
                        end
                    end
                end
            end
            2'd1: begin
                tx_en <= 1'b1;
                txd <= {pseudo_cabecera, cabecera_udp};
                envia <= 1'b1;
                estado <= 2'd0;
            end
        endcase
    end
end

endmodule
