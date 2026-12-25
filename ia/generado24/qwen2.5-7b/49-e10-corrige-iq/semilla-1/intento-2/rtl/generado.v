module corrige_iq #(
    parameter WIDTH_IQ = 12
)(
    input wire clk,
    input wire rst,
    input wire [WIDTH_IQ-1:0] i,
    input wire [WIDTH_IQ-1:0] q,
    input wire val,
    input wire cambia,
    input wire retrasa,
    output reg [WIDTH_IQ-1:0] i_o,
    output reg [WIDTH_IQ-1:0] q_o,
    output reg val_o
);
    reg [WIDTH_IQ-1:0] i_ant;
    reg cambia_d, retrasa_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            i_ant <= 0;
            cambia_d <= 0;
            retrasa_d <= 0;
            val_o <= 0;
            i_o <= 0;
            q_o <= 0;
        end else begin
            cambia_d <= cambia;
            retrasa_d <= retrasa;

            if (val) begin
                i_ant <= i;

                if (retrasa) begin
                    i_o <= i_ant;
                end else begin
                    i_o <= i;
                end

                q_o <= q;
                val_o <= 1;
            end else begin
                i_o <= i_o;
                q_o <= q_o;
                val_o <= 0;
            end
        end
    end

endmodule
