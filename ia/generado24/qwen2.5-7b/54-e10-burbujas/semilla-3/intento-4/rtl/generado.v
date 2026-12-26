module motor_burbujas #(parameter P=54, parameter NZ=30, parameter Memoria=16, parameter escrituras=8, parameter palabras_entrada=2) (
    input wire rst,
    input wire [P-1:0] forma,
    input wire [NZ-1:0] red,
    input wire [Memoria-1:0][P-1:0] pesos,
    output reg val_sal,
    output reg [15:0] burbujas
);

reg [L_LIM+31:0] ciclos;
reg [27:0] latencia;
reg found;

initial begin
    if (rst) begin
        ciclos <= 0;
        burbujas <= 0;
        latencia <= 0;
        found <= 0;
    end else begin
        val_sal <= 0;
    end
end

always @(posedge rst or posedge val_sal) begin
    if (rst) begin
        ciclos <= 0;
        burbujas <= 0;
        latencia <= 0;
        found <= 0;
    end else if (val_sal) begin
        ciclos <= 0;
        latencia <= 0;
        found <= 0;
    end
end

always @(posedge val_sal or posedge rst) begin
    if (rst) begin
        ciclos <= 0;
        found <= 0;
    end else if (val_sal) begin
        for (int i = 0; i < L_LIM; i = i + 1) begin
            if ((ciclos[i+32] == 1) && (ciclos[i+1:0] != 0)) begin
                latencia <= {latencia[26:0], ciclos[i]};
                found <= 1;
                break;
            end
        end
        val_sal <= 0;
    end else if (!found) begin
        for (int i = 0; i < L_LIM; i = i + 1) begin
            if ((ciclos[i+32] == 1) && (ciclos[i+1:0] != 0)) begin
                burbujas <= ciclos[i+1:0];
                found <= 1;
                break;
            end
        end
    end else begin
        for (int i = 0; i < L_LIM; i = i + 1) begin
            if ((ciclos[i+32] == 1) && (ciclos[i+1:0] != 0)) begin
                ciclos <= {ciclos[i+1:0], 32'b0};
                found <= 0;
                break;
            end
        end
    end
end

always @(posedge val_sal or posedge rst) begin
    if (rst) begin
        ciclos <= 0;
    end else if (val_sal) begin
        for (int i = 0; i < L_LIM; i = i + 1) begin
            if ((ciclos[i+32] == 1) && (ciclos[i+1:0] != 0)) begin
                ciclos <= {ciclos[i+1:0], 32'b0};
                break;
            end
        end
    end else if (!found) begin
        for (int i = 0; i < L_LIM; i = i + 1) begin
            if ((ciclos[i+32] == 1) && (ciclos[i+1:0] != 0)) begin
                ciclos <= {ciclos[i+1:0], 32'b0};
                break;
            end
        end
    end else begin
        for (int i = 0; i < L_LIM; i = i + 1) begin
            if ((ciclos[i+32] == 1) && (ciclos[i+1:0] != 0)) begin
                ciclos <= {ciclos[i+1:0], 32'b0};
                break;
            end
        end
    end
end

endmodule
