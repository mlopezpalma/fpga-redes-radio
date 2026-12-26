module corrige_iq (
    input wire clk,
    input wire rst,
    input wire cambia,
    input wire retrasa,
    input wire [11:0] i,
    input wire [11:0] q,
    input wire val,
    output reg [11:0] i_o,
    output reg [11:0] q_o,
    output reg val_o
);
    reg [11:0] i_ant;
    reg cambia_reg, retrasa_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            i_ant <= 12'b0;
            cambia_reg <= 0;
            retrasa_reg <= 0;
        end else begin
            cambia_reg <= cambia;
            retrasa_reg <= retrasa;
        end
    end

    always @(*) begin
        if (retrasa_reg) begin
            i_o = i_ant;
        end else begin
            i_o = i;
        end
        q_o = q;
        val_o = val;
        if (cambia_reg) begin
            i_o <= q_o;
            q_o <= i_o;
        end
    end
endmodule
