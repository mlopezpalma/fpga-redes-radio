module biquad_df2t #(parameter W=16, parameter C=18) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    input wire [C-1:0] b0, b1, b2,
    input wire [C-1:0] a1, a2,
    input wire modo,
    input wire sat,
    output reg val_sal,
    output reg [W-1:0] y,
    output reg desb
);
    reg signed [C+1:0] s1;
    reg signed [C+1:0] s2;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            y <= 0;
            desb <= 0;
            s1 <= 0;
            s2 <= 0;
        end else if (val_ent) begin
            case ({modo, sat})
                2'b00: begin // redondeo al más cercano
                    val_sal <= 1;
                    y <= {s1[W-1:0], 1'b0};
                    desb <= 0;
                end
                2'b01: begin // trunca hacia 0
                    val_sal <= 1;
                    y <= {s1[W-1:0]};
                    if (s1 >= 0) begin
                        desb <= 0;
                    end else begin
                        desb <= 1;
                    end
                end
                2'b10: begin // satura
                    val_sal <= 1;
                    y <= {s1[W-1], W{1'b0}};
                    if (s1[W] == 1) begin
                        desb <= 1;
                    end else begin
                        desb <= 0;
                    end
                end
            endcase
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s1 <= 0;
            s2 <= 0;
        end else if (val_ent && val_sal) begin
            s1 <= b1 * x - a1 * y + s2;
            s2 <= b2 * x - a2 * y;
        end
    end

endmodule
