module top (
    input logic clk,
    input logic rst,

    // Entradas de valores y señales
    input logic ent_val,
    input logic [0 : 1] ent_pri, // k = 0
    input logic [0 : 1] ent_ult, // k = K-1

    // Entrada de A (R×K)
    input logic signed [(2*8)-1 : 0] a_col,

    // Entrada de B (K×6)
    input logic signed [(6*8)-1 : 0] b_fila,

    // Salidas
    output logic sal_val,
    output logic signed [(2*6*24)-1 : 0] c
);

systolic_rc #(parameter R = 2, C = 6, W = 8, ACC = 24) u_sistolico (
    .clk(clk),
    .rst(rst),

    // Entradas de valores y señales
    .ent_val(ent_val),
    .ent_pri(ent_pri), 
    .ent_ult(ent_ult),

    // Entrada de A (R×K)
    .a_col(a_col),

    // Entrada de B (K×C)
    .b_fila(b_fila),

    // Salidas
    .sal_val(sal_val),
    .c(c)
);

endmodule

module systolic_rc #(parameter R = 2, C = 6, W = 8, ACC = 24) (
    input logic clk,
    input logic rst,

    // Entradas de valores y señales
    input logic ent_val,
    input logic [0 : 1] ent_pri, // k = 0
    input logic [0 : 1] ent_ult, // k = K-1

    // Entrada de A (R×K)
    input logic signed [(R*W)-1 : 0] a_col,

    // Entrada de B (K×C)
    input logic signed [(C*W)-1 : 0] b_fila,

    // Salidas
    output logic sal_val,
    output logic signed [(R*C*ACC)-1 : 0] c
);

// Registros y señales internas
logic signed [W-1 : 0] a_reg[R];
logic signed [W-1 : 0] b_reg[C];
logic signed [(R*C*ACC)-1 : 0] c_reg;

logic signed [W-1 : 0] prod;
logic [0 : 1] k;

// Comportamiento
always_ff @(posedge clk or posedge rst) begin
    if (rst)
        begin
            sal_val <= 1'b0;
            c <= 'b0;
            k <= 2'b00;
        end else begin
            // Actualiza el registro de entrada del PE y el producto
            if (ent_val && !k[0])
                a_reg[0] <= {a_col[(W*0)+: W]};
            for (int i = 1; i < R; i++)
                a_reg[i] <= a_reg[i-1];
            
            // Actualiza el registro de entrada del PE y el producto
            if (ent_val && !k[0])
                b_reg[0] <= {b_fila[(W*0)+: W]};
            for (int j = 1; j < C; j++)
                b_reg[j] <= b_reg[j-1];

            // Actualiza k y el registro del producto
            if (ent_pri[0])
                k <= ent_pri;
            else if (ent_ult[0])
                begin
                    prod <= a_reg[k[0]] * b_reg[k[1]];
                    c_reg <= {c_reg[(R*C*ACC-1)-: ACC], prod};
                end

            // Actualiza la salida del producto
            sal_val <= ent_val && !k[0];
        end
end

// Salida del producto final
assign c = c_reg;

endmodule
