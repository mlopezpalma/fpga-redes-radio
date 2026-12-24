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
    output reg valido_b
);

parameter N = 2;
parameter D = 8;

// Dominio A: Registre nivel_a y biestable de conmutación por pulso_a
always_ff @(posedge clk, negedge rst) begin
    if (rst)
        nivel_a <= 0;
    else if (pulso_a)
        nivel_a <= ~nivel_a;
end

assign ocupado_a = pet_a ^ {D{nivel_a}};

// Dominio B: Sincronizadores de N biestables con (* ASYNC_REG = "TRUE" *)
reg [N-1:0] flip_flops_b;

always_ff @(posedge clk_b, negedge rst_b) begin
    if (rst_b)
        flip_flops_b <= 8'b0;
    else if (pulso_b)
        flip_flops_b <= {flip_flops_b[N-2:0], pet_b};
end

// Captura de dato_b y valido_b un ciclo cuando cambia la petición
always @(posedge clk_b, negedge rst_b) begin
    if (rst_b)
        valido_b <= 0;
    else if (pulso_b && pet_b)
        valido_b <= 1;
end

assign dato_b = flip_flops_b[D];

endmodule
