// Módulo para el decodificador con filtro de cuadratura x4
module cuadratura_filtro #(parameter PW=32, K=4) (
    input logic clk,
    input logic rst,
    input logic a,
    input logic b,
    output logic signed [PW-1:0] pos,
    output logic err
);

// Sincronizador de dos biestables por entrada
reg sync_a, sync_b;

always @(posedge clk)
begin
    if (rst)
        sync_a <= 1'b0;
    else
        sync_a <= a;
end

always @(posedge clk)
begin
    if (rst)
        sync_b <= 1'b0;
    else
        sync_b <= b;
end

// Filtro de cuadratura x4
Filtro filtro (.K(K), .PW(PW));

// Puertos de salida
assign pos = filtro.pos;
assign err = filtro.err;

// Módulo para el filtro de cuadratura x4
module Filtro (
    input logic K,
    input logic PW,
    input logic clk,
    input logic rst,
    input logic a,
    input logic b,
    output logic signed [PW-1:0] pos,
    output logic err
);

reg [2:0] sa, sb;
reg [2:0] fa, fb, pa, pb;
reg [3:0] na, nb;

always @(posedge clk)
begin
    if (rst)
        begin
            sa <= 3'b000;
            sb <= 3'b000;
            fa <= a;
            fb <= b;
            pa <= a;
            pb <= b;
            na <= 4'd0;
            nb <= 4'd0;
            pos <= 32'd0;
            err <= 1'b0;
        end
    else
        begin
            sa <= ((sa << 1) | a) & 3;
            sb <= ((sb << 1) | b) & 3;

            fa <= (fa ^ pa);
            fb <= (fb ^ pb);

            if (rst)
                begin
                    pa <= a;
                    pb <= b;
                end
            else
                begin
                    for (int i = 0; i < K-1; i++)
                        begin
                            case ({sa[2:1], sb[2:1]})
                                3'b00 : na <= nb <= 4'd0;
                                3'b01 : if (na == 4'd15) na <= 4'd0 else na <= na + 1;
                                3'b10 : if (nb == 4'd15) nb <= 4'd0 else nb <= nb + 1;
                                3'b11 : begin
                                        if ((sa[2] ^ fa) && (sb[2] ^ fb))
                                            begin
                                                pos <= {pos, 1'b-1};
                                            end
                                        else if ((fa ^ pa) && (fb ^ pb))
                                            begin
                                                pos <= {pos, 1'b+1};
                                            end
                                    end
                                default : ;
                            endcase

                            case ({sa[2:1], sb[2:1]})
                                3'b00 : nb <= 4'd0;
                                3'b01 : if (nb == 4'd15) nb <= 4'd0 else nb <= nb + 1;
                                3'b10 : if (na == 4'd15) na <= 4'd0 else na <= na + 1;
                                3'b11 : begin
                                        if ((sa[2] ^ fa) && (sb[2] ^ fb))
                                            begin
                                                pos <= {pos, 1'b+1};
                                            end
                                        else if ((fa ^ pa) && (fb ^ pb))
                                            begin
                                                pos <= {pos, 1'b-1};
                                            end
                                    end
                                default : ;
                            endcase

                            case ({sa[2:1], sb[2:1]})
                                3'b00 : na <= nb <= 4'd0;
                                3'b01 : if (na == 4'd15) na <= 4'd0 else na <= na + 1;
                                3'b10 : if (nb == 4'd15) nb <= 4'd0 else nb <= nb + 1;
                                3'b11 : begin
                                        if ((sa[2] ^ fa) && (sb[2] ^ fb))
                                            begin
                                                pos <= {pos, 1'b-1};
                                            end
                                        else if ((fa ^ pa) && (fb ^ pb))
                                            begin
                                                pos <= {pos, 1'b+1};
                                            end
                                    end
                                default : ;
                            endcase

                        end
                end
        end
end

assign err = (sa[2] ^ sb[2]);

endmodule
