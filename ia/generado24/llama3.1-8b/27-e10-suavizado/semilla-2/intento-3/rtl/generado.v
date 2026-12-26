module suavizado (
    input clk,
    input rst,
    input signed [W-1:0] x,
    output reg signed [W-1:0] val_sal,
    output reg signed [W-1:0] y
);

// Constantes
parameter W = 16;
parameter K = 4;

// Registros del estado
reg signed [W+K-1:0] state; // Cambiado a signed para que coincida con la entrada x

always @(posedge clk)
begin
    if (rst)
        state <= 0;
    else
        state <= state + {x, ~state[K]};
end

// Filtro de un polo
assign val_sal = (state >> K) + {{(W-K){1'b0}}, state[K-1:0]};

always @(posedge clk)
begin
    if (rst)
        y <= 0;
    else
        y <= val_sal;
end

endmodule
