module nco_fase #(
    parameter N = 32,
    parameter P = 12,
    parameter A = 16
) (
    input wire clk,
    input wire rst,
    input wire [P-1:0] desfase,
    input wire [N-1:0] fcw,
    output reg signed [A-1:0] seno,
    output reg signed [A-1:0] coseno
);

localparam m = P - 2;
localparam half_m = (1 << m);
localparam full_m = (half_m * 2) - 1;

reg [N-1:0] acumulador;
reg [P-1:0] indice;
wire signed [A-1:0] seno_interno, coseno_interno;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        acumulador <= 0;
        indice <= 0;
        seno <= 0;
        coseno <= 0;
    end else begin
        acumulador <= {fcw, acumulador[P-1:0]};
        indice <= acumulador[N-P+P-1:N-P] + desfase;
        if (indice >= half_m) begin
            indice <= full_m - indice + 1;
        end
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        seno_interno <= 0;
        coseno_interno <= 0;
    end else begin
        case ({indice[1:0], indice[P-2]})
            4'b0000, 4'b0001: begin
                seno_interno <= 0;
                coseno_interno <= 0;
            end
            4'bx110, 4'bx111: begin
                seno_interno <= 0;
                coseno_interno <= 0;
            end
            default:
                if (indice[0]) begin
                    case(indice)
                        half_m - 1: begin
                            seno_interno <= -2**(A-1);
                            coseno_interno <= 2**(A-1) - 1;
                        end
                        half_m: begin
                            seno_interno <= 2**(A-1) - 1;
                            coseno_interno <= -2**(A-1);
                        end
                        half_m + 1: begin
                            seno_interno <= -2**(A-1);
                            coseno_interno <= 2**(A-1) - 1;
                        end
                        full_m - 1: begin
                            seno_interno <= 2**(A-1) - 1;
                            coseno_interno <= -2**(A-1);
                        end
                    endcase
                end else begin
                    case(indice)
                        0:    begin
                            seno_interno <= -2**(A-1);
                            coseno_interno <= 0;
                        end
                        1:    begin
                            seno_interno <= 2**(A-1) - 1;
                            coseno_interno <= 0;
                        end
                        half_m - 2: begin
                            seno_interno <= 0;
                            coseno_interno <= -2**(A-1);
                        end
                        half_m - 1: begin
                            seno_interno <= 2**(A-1) - 1;
                            coseno_interno <= -2**(A-1);
                        end
                    endcase
                end
        endcase
    end
end

assign seno = seno_interno;
assign coseno = coseno_interno;

endmodule
