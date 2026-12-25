module suavizado #(parameter W=16, parameter K=4) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input logic [W-1:0] x,
    output reg val_sal,
    output logic [W-1:0] y
);
    localparam WIDTH = W + K;
    reg [WIDTH-1:0] state;

    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= 0;
        else if (val_ent)
            state <= state + x - (state >> K);
    end

    // Redondeo al más cercano
    assign y = (state + (1 << (K-1))) >> K;

    // Verificar si la salida no es cero para val_sal
    assign val_sal = (y != 0);

endmodule
