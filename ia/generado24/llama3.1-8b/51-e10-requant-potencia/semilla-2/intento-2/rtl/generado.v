module neurona_pot2 (
    input clk,
    input rst,
    input val,
    input primero,
    input ultimo,
    input signed [BX-1:0] x,
    input signed [BW-1:0] w,
    input signed [(WA+1)-1:0] sesgo, // Sumando tiene que tener una dimension de (WA+2)
    input [5:0] desp,
    output reg signed [BX-1:0] y,
    output reg val_sal
);

reg [NLOG-1:0] acc;
reg [(WA+2)-1:0] sumando;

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
            6'd1: y <= $signed(acc >> 7);
            6'd2: y <= $signed(acc >> 14);
            6'd3: y <= $signed(acc >> 21);
            6'd4: y <= $signed(acc >> 28);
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

endmodule
