module cnn_rapida
(
    input       clk,
    input       rst,
    input [7:0] pix_e,
    output      c1_val,
    output      p1_val,
    output [31:0] c1_pix,
    output [31:0] p1_pix,
    input       val_s,
    input       sof_s,
    output      c2_val,
    output [63:0] c2_pix,
    output [63:0] pix_s
);

parameter PI = 2;
parameter PO = 2;

wire [7:0] pix_e_reg[PI-1:0];
reg [31:0] c1_pix_out, p1_pix_out;
wire c1_val_out, p1_val_out;

conv3x3 #(.CI(8), .CO(4)) conv1 (
    .clk(clk),
    .rst(rst),
    .pix_e(pix_e_reg[0]),
    .val_e(1'b1),
    .c1_val(c1_val_out),
    .p1_val(p1_val_out),
    .c1_pix(c1_pix_out),
    .p1_pix(p1_pix_out)
);

reg [31:0] c1_pix_reg[PO-1:0];
wire [31:0] pix_e_shifted[PI-1:0];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (int i = 0; i < PI; i = i + 1) begin
            pix_e_reg[i] <= 8'b0;
        end
        c1_pix_reg[0] <= 32'b0;
        p1_pix_reg[0] <= 32'b0;
    end else if (val_s && sof_s) begin
        for (int i = 0; i < PI; i = i + 1) begin
            pix_e_shifted[i] <= pix_e_reg[i];
        end
        c1_pix_reg[0] <= c1_pix_out;
        p1_pix_reg[0] <= p1_pix_out;
    end else if (c1_val_out && p1_val_out) begin
        for (int i = 0; i < PO-1; i = i + 1) begin
            pix_e_shifted[i] <= pix_e_reg[i+1];
            c1_pix_reg[i+1] <= c1_pix_reg[i];
            p1_pix_reg[i+1] <= p1_pix_reg[i];
        end
    end else if (PI-1 > 0 && c1_val_out) begin
        pix_e_shifted[PI-1] <= pix_e_reg[0];
        c1_pix_reg[PI-1] <= c1_pix_reg[PI-2];
        p1_pix_reg[PI-1] <= p1_pix_reg[PI-2];
    end
end

wire [63:0] c2_pix_out, pix_s_out;
reg c2_val_out;

maxpool2 #(.CI(4), .CO(8)) maxpool1 (
    .clk(clk),
    .rst(rst),
    .c1_pix({c1_pix_reg[0], c1_pix_reg[1]}),
    .p1_pix({p1_pix_reg[0], p1_pix_reg[1]}),
    .val_e(1'b1),
    .val_s(c2_val_out),
    .pix_s(pix_s_out)
);

assign c2_pix = {c2_pix_out, pix_s_out};
assign c2_val = c2_val_out;

endmodule
