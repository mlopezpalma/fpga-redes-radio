module suavizado (
    input clk,
    input rst,
    input signed [W-1:0] val_ent,
    input signed [W-1:0] x,  // Agregada esta entrada para recibir la señal x
    output reg signed [W-1:0] y,
    output signed [W-1:0] val_sal
);

// Constantes
parameter W = 16;
parameter K = 4;

// Registros del estado
reg [W+K-1:0] state;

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
