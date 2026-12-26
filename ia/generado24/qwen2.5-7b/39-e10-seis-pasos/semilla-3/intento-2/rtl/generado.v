module seis_pasos (
    input wire clk,
    input wire rst,
    input wire [2:0] hall,
    input wire sentido,
    input wire pwm,
    output reg [5:0] puertas,
    output reg error
);
    localparam [3:0] FASES = 4'b0110; // a, b, c en orden de prioridad
    localparam [2:0] DESFASE = 3'b000, 3'b010, 3'b100;
    reg [5:0] hall_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            puertas <= 6'b000000;
            error <= 1'b1;
            hall_reg <= 3'b000;
        end else begin
            hall_reg <= hall;
            case ({hall[2], hall[1], hall[0]})
                3'b000: begin
                    error <= 1'b1;
                    puertas <= 6'b000000;
                end
                default: begin
                    error <= 1'b0;
                    puertas <= 6'b000000;
                    if (hall_reg != {DESFASE[(sentido ? 2 : 0)], DESFASE[(!sentido ? 2 : 0)]}) begin
                        for (integer i = 0; i < 3; i = i + 1) begin
                            puertas[2*i] <= (hall_reg == FASES[i/sentido]) & pwm;
                            puertas[2*i+1] <= (hall_reg != FASES[i/sentido]) | !pwm;
                        end
                    end else begin
                        error <= 1'b1;
                    end
                end
            endcase
        end
    end

endmodule
