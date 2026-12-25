module integrador_xs #(parameter W=16, A=20) (
    input  wire clk,
    input  wire rst,
    input  signed [W-1:0] x,
    input  wire x_val,
    input  wire resta,
    output reg signed [A-1:0] y,
    output reg sat
);
    reg signed [W+1:0] xs;
    reg x_val_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            sat <= 0;
            xs <= 0;
            x_val_reg <= 0;
        end else begin
            // Register the value of x_val to ensure it is stable for two cycles
            x_val_reg <= x_val;

            if (x_val) begin
                xs <= {1'b0, x} - resta * xs[W:0];
            end

            // Update y and saturation only after two cycles of x_val being high
            if (!rst && !x_val && x_val_reg) begin
                if (y != 0 || sat != 0) begin
                    y <= xs[A-1:A-2];
                    sat <= |xs[A-1:A-2];
                end
            end
        end
    end
endmodule
