module integrador_asim #(parameter W=16, A=20) (
    input  wire clk,
    input  wire rst,
    input  wire x_val,
    input  wire resta,
    input  wire [W-1:0] x,
    output reg [A-1:0] y,
    output reg sat
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            sat <= 0;
        end else if (x_val) begin
            if (resta) begin
                y <= y - x;
            end else begin
                y <= y + x;
            end

            // Saturación asimétrica
            if (y > (1 << A) - 1) begin
                sat <= 1;
                y <= (1 << A) - 1; // Máximo valor
            end else if (y < -(1 << (A-1))) begin
                sat <= 1;
                y <= -(1 << (A-1)); // Mínimo valor
            end else begin
                sat <= 0;
            end
        end
    end
endmodule
