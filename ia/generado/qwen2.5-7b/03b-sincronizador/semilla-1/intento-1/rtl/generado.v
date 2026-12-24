module sincronizador (
    input clk,
    input rst,
    output reg nivel_a,
    input pulso_a,
    input pet_a,
    input envia_a,
    output reg ocupado_a,
    input clk_b,
    input rst_b,
    input pulso_b,
    input pet_b,
    output dato_b,
    output valido_b
);

parameter N = 2;
parameter D = 8;

// Dominio A
always_ff @(posedge clk, posedge rst) begin
    if (rst)
        nivel_a <= 0;
    else if (pulso_a)
        nivel_a <= ~nivel_a;
end

assign ocupado_a = pet_a ^ {D{nivel_a}};

// Dominio B
reg [N-1:0] flip_flops_b;
always_ff @(posedge clk_b, posedge rst_b) begin
    if (rst_b)
        flip_flops_b <= 0;
    else if (pulso_b)
        flip_flops_b <= {flip_flops_b[N-2:0], pet_b};
end

assign dato_b = flip_flops_b[D];
assign valido_b = ~flip_flops_b[D];

(* ASYNC_REG = "TRUE" *)
always @(posedge clk_b, posedge rst_b) begin
    if (rst_b)
        valid_b <= 0;
    else if (valido_b && pet_b)
        valid_b <= 1;
end

endmodule
