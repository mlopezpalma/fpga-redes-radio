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

// Dominio B
reg [N-1:0] biestables_b;
always @(posedge clk_b or posedge rst_b) begin
    if (rst_b) for (int i=0; i<N; i++) biestables_b[i] <= 0;
    else begin
        reg [D-1:0] nuevo_dato_b;
        always @(posedge clk_b or negedge pet_a) begin
            if (!pet_a) nuevo_dato_b <= dato_b;
            else for (int i=0; i<N; i++) biestables_b[i] <= biestables_b[i] ^ nuevo_dato_b[i];
        end

        always @(posedge clk_b or negedge pet_a) begin
            if (!pet_a) begin
                valido_b <= 1;
                for (int i=0; i<N; i++) biestables_b[i] <= 0;
            end else valido_b <= 0;
        end

        always @(posedge clk_b or negedge pet_a) begin
            if (!pet_a) dato_a <= nuevo_dato_b;
            else for (int i=0; i<N; i++) biestables_b[i] <= 0;
        end
    end
end

endmodule
