module neurona_pot2 (
    input clk,
    input rst,
    input val,
    input primero,
    input ultimo,
    input signed [7:0] x, // Se asume que BX es 8
    input signed [7:0] w, // Se asume que BW es 8
    input signed [15:0] sesgo, // Se asume que WA es 16
    input [5:0] desp,
    output reg signed [7:0] y,
    output reg val_sal
);

reg [31:0] acc;
reg [15:0] sumando;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        acc <= 0;
        sumando <= 0;
    end else begin
        if (primero) begin
            val_sal <= 0;
            y <= 0;
            sumando <= sesgo;
        end else if (ultimo) begin
            val_sal <= 1;
            y <= 0;
        end else if (val) begin
            acc <= acc + sumando;
            sumando <= {w, x};
        end
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y <= 0;
    end else begin
        case (desp)
            6'd1: y <= $signed(acc[7:0]);
            6'd2: y <= $signed(acc[15:8]);
            6'd3: y <= $signed(acc[23:16]);
            6'd4: y <= $signed(acc[31:24]);
            default: y <= 0;
        endcase
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_sal <= 0;
    end else begin
        case (desp)
            6'd1: val_sal <= acc[31];
            6'd2: val_sal <= acc[30];
            6'd3: val_sal <= acc[29];
            6'd4: val_sal <= acc[28];
            default: val_sal <= 0;
        endcase
    end
end

always @* begin
    if (rst) begin
        y <= 0;
    end else begin
        y <= ($signed(acc >> (desp - 1)) + 1) / 2;
    end
end

endmodule
