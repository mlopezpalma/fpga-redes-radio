module sincronizador #(
    parameter N=2,
    parameter D=8
) (
    input wire clk,
    input wire rst,
    input wire [D-1:0] dato_a,
    output reg [D-1:0] nivel_a,
    input wire pet_a,
    output reg ocupado_a,
    input wire clk_b,
    input wire rst_b,
    input wire [D-1:0] dato_b,
    output reg [D-1:0] nivel_b,
    output reg valido_b
);

    // Dominio A
    reg [N-1:0] biestable_a;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            biestable_a <= 0;
            ocupado_a <= 0;
            nivel_a <= 0;
        end else begin
            if (!ocupado_a && pet_a) begin
                biestable_a[0] <= 1;
                ocupado_a <= 1;
            end else if (ocupado_a && !pet_a) begin
                for (int i = 0; i < N-1; i = i + 1) begin
                    biestable_a[i+1] <= biestable_a[i];
                end
                nivel_a <= dato_a;
                ocupado_a <= 0;
            end
        end
    end

    // Dominio B
    reg [N-1:0] biestables_b;
    always @(posedge clk_b or posedge rst_b) begin
        if (rst_b) begin
            biestables_b <= 0;
            nivel_b <= 0;
            valido_b <= 0;
        end else begin
            // Detectar flanco de pulso_b
            wire flanco_b = ~biestables_b[0] & biestables_b[N-1];
            
            if (flanco_b && !valido_b) begin
                for (int i = 0; i < N-1; i = i + 1) begin
                    biestables_b[i+1] <= biestables_b[i];
                end
                nivel_b <= dato_b;
                valido_b <= 1;
            end else if (!flanco_b && valido_b) begin
                valido_b <= 0;
            end
        end
    end

endmodule
