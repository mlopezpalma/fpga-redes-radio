module corrige_iq (
    input  wire clk,
    input  wire rst,
    input  wire cambia,
    input  wire retrasa,
    input  wire [11:0] i,
    input  wire [11:0] q,
    input  wire val,
    output reg  [11:0] i_o,
    output reg  [11:0] q_o,
    output reg         val_o
);
    reg cambia_r;
    reg retrasa_r;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cambia_r <= 0;
            retrasa_r <= 0;
        end else begin
            cambia_r <= cambia;
            retrasa_r <= retrasa;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            i_o <= 12'd0;
            q_o <= 12'd0;
            val_o <= 0;
        end else if (val) begin
            if (retrasa_r) begin
                i_o <= i;
                q_o <= q;
                val_o <= 1;
            end else if (cambia_r) begin
                i_o <= q;
                q_o <= i;
                val_o <= 1;
            end else begin
                i_o <= i;
                q_o <= q;
                val_o <= 1;
            end
        end else begin
            i_o <= i_o;
            q_o <= q_o;
            val_o <= 0;
        end
    end
endmodule
