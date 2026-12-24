module 47a_sistolico(
    input  logic clk,
    input  logic rst,

    output logic [W-1:0] a_col,
    output logic [W-1:0] b_fila,

    output logic ent_val,
    output logic ent_pri,
    output logic ent_ult,

    output logic sal_val,

    output logic [ACC-1:0] c
);

parameter N = 4;
parameter W = 8;
parameter ACC = 24;

logic signed [W-1:0] a_reg [N-1:0][N-1:0];
logic signed [W-1:0] b_reg [N-1:0][N-1:0];

logic signed [ACC-1:0] p_reg [N-1:0][N-1:0];

logic signed [ACC-1:0] c_reg;

logic ent_val_reg;
logic ent_pri_reg;
logic ent_ult_reg;

logic sal_val_reg;

always_ff @(posedge clk) begin
    if (rst) begin
        a_col <= 0;
        b_fila <= 0;
        ent_val <= 0;
        ent_pri <= 0;
        ent_ult <= 0;
        c <= 0;
    end else begin
        if (ent_val_reg) begin
            a_col <= a_reg[ent_pri_reg][ent_ult_reg];
            b_fila <= b_reg[ent_pri_reg][ent_ult_reg];
        end

        if (ent_pri_reg) begin
            p_reg[ent_pri_reg][ent_ult_reg] <= a_reg[ent_pri_reg][ent_ult_reg] * b_reg[ent_pri_reg][ent_ult_reg];
        end

        if (ent_ult_reg) begin
            c_reg <= p_reg[ent_pri_reg][ent_ult_reg];
        end

        ent_val_reg <= ent_val;
        ent_pri_reg <= ent_pri;
        ent_ult_reg <= ent_ult;

        sal_val_reg <= 1'b0;
    end
end

always_comb begin
    for (int i = 0; i < N; i++) begin
        for (int j = 0; j < N; j++) begin
            a_reg[i][j] <= {a_col[W-1:W-i], a_col[W-i-1:0]};
            b_reg[i][j] <= {b_fila[W-1:W-j], b_fila[W-j-1:0]};
        end
    end

    for (int i = 0; i < N; i++) begin
        for (int j = 0; j < N; j++) begin
            p_reg[i][j] <= a_reg[i][j] * b_reg[i][j];
        end
    end

    c <= {c_reg[ACC-1:ACC-N*N], c_reg[ACC-N*N-1:0]};
end

always_comb begin
    sal_val <= 1'b0;
    if (ent_pri_reg && ent_ult_reg) begin
        sal_val <= 1'b1;
    end
end

endmodule
