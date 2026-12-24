module sincronizador #(
    parameter N = 2,
    parameter D = 8
) (
    input wire clk, rst,
    output reg nivel_a,
    input wire pet_a, envia_a,
    output reg ocupado_a,
    input wire clk_b, rst_b,
    input wire [D-1:0] dato_b,
    output reg [D-1:0] dato_a,
    output reg valido_b
);

// Dominio A
always @(posedge clk or posedge rst) begin
    if (rst) nivel_a <= 0;
    else if (pet_a && !ocupado_a) nivel_a <= ~nivel_a;
end

assign ocupado_a = pet_a ^ nivel_a;

// Reconocimiento de sincronización en B
reg [N-1:0] biestables_b;
always @(posedge clk_b or posedge rst_b) begin
    if (rst_b) for (int i=0; i<N; i++) biestables_b[i] <= 0;
end

always @(negedge pet_a) begin
    valido_b <= 1;
    for (int i=0; i<N; i++) biestables_b[i] <= 0;
end

// Actualización del dato en B
always @(posedge clk_b or negedge pet_a) begin
    if (!pet_a) begin
        dato_a <= dato_b;
        for (int i=0; i<N; i++) biestables_b[i] <= 1 - biestables_b[i];
    end
end

endmodule
