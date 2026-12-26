module seis_pasos (
    input clk,
    input rst,
    input [2:0] hall,
    input sentido,
    input pwm,
    output reg [5:0] puertas,
    output error
);

parameter [2:0][3:0] tabla = {
    3'b001, 3'b010, 3'b011,
    3'b100, 3'b101, 3'b111
};

// Estado inicial
reg [2:0] estado = 3'b000;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        estado <= 3'b000;
        puertas <= 6'b0;
        error <= 1;
    end else if (hall == 3'b000 || hall == 3'b111) begin
        puertas <= 6'b0;
        error <= 1;
    end else begin
        case (estado)
            3'b000: begin
                if (hall == 3'b001) estado <= 3'b001; // Hall A
            end
            3'b001: begin
                if (hall == 3'b010) estado <= 3'b010; // Hall B
            end
            3'b010: begin
                if (hall == 3'b011) estado <= 3'b011; // Hall C
            end
            3'b011: begin
                if (hall == 3'b100) estado <= 3'b100; // Hall A
            end
            3'b100: begin
                if (hall == 3'b101) estado <= 3'b101; // Hall B
            end
            3'b101: begin
                if (hall == 3'b110) estado <= 3'b111; // Hall C
            end
        endcase
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        puertas <= 6'b0;
        error <= 1;
    end else begin
        reg [5:0] puertas_n;
        puertas_n[2*tabla[estado][sense] + sense] <= pwm;
        puertas_n[5:3] <= 3'b110 - tabla[estado];
        if (tabla[estado][sense] == 0) puertas_n[2*tabla[estado][!sense] + !sense] <= 1;
        puertas <= puertas_n;
        error <= 0;
    end
end

reg sense;
always @(*) begin
    sense = sentido ? ~tabla[estado][1] : tabla[estado][1];
end

endmodule
