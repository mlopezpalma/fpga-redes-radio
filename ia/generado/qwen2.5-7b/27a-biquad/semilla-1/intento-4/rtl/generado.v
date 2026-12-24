module biquad #(
    parameter W = 16,
    parameter C = 18
) (
    input  logic clk,
    input  logic rst,
    input  logic val_ent,
    input  logic [W-1:0] x,
    output logic [W+C+2:0] y_int,
    output logic desb,
    output logic sat,
    output logic re,
    input  logic modo,
    input  logic sat_en,
    input  logic re_en
);
    localparam W_C = W + C;
    logic [W_C+3:0] acc;
    logic [W-1:0] y_reg, e_reg;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            acc <= 0;
            y_reg <= 0;
            e_reg <= 0;
        end else begin
            if (val_ent) begin
                acc <= {acc[W_C+2:0], x};
            end else begin
                acc <= acc[W_C-1:W];
            end
        end
    end

    always_comb begin
        case (modo)
            0: begin
                re <= 1'b1;
                if (sat_en) begin
                    e_reg = acc - {re_en ? 2'd2 : 0, y_reg};
                    if (e_reg >= 2**(C-1)) begin
                        desb = 1'b1;
                        y_int = {C{1'b0}} + e_reg[C-2:0];
                    end else if (e_reg < -2**(C-1)) begin
                        desb = 1'b1;
                        y_int = {C{1'b0}} + e_reg[C-2:0];
                    end else begin
                        y_int = acc[W_C-1:W] + (re_en ? 2'd2 * y_reg[W-1:0] - y_reg[W-2:0] : y_reg[W-1:0]);
                    end
                end else begin
                    e_reg = acc - {re_en ? 2'd2 : 0, y_reg};
                    if (e_reg >= 2**(C-1)) begin
                        desb = 1'b1;
                        y_int = {C{1'b0}} + e_reg[C-2:0];
                    end else if (e_reg < -2**(C-1)) begin
                        desb = 1'b1;
                        y_int = {C{1'b0}} + e_reg[C-2:0];
                    end else begin
                        y_int = acc[W_C-1:W] + (re_en ? 2'd2 * y_reg[W-1:0] - y_reg[W-2:0] : y_reg[W-1:0]);
                    end
                end
            end
            1: begin
                re <= 1'b0;
                if (sat_en) begin
                    e_reg = acc - {re_en ? 2'd2 : 0, y_reg};
                    if (e_reg >= 2**(C-1)) begin
                        desb = 1'b1;
                        y_int = {C{1'b0}} + e_reg[C-2:0];
                    end else if (e_reg < -2**(C-1)) begin
                        desb = 1'b1;
                        y_int = {C{1'b0}} + e_reg[C-2:0];
                    end else begin
                        y_int = acc[W_C-1:W] + (re_en ? 2'd2 * y_reg[W-1:0] - y_reg[W-2:0] : y_reg[W-1:0]);
                    end
                end else begin
                    e_reg = acc - {re_en ? 2'd2 : 0, y_reg};
                    if (e_reg >= 2**(C-1)) begin
                        desb = 1'b1;
                        y_int = {C{1'b0}} + e_reg[C-2:0];
                    end else if (e_reg < -2**(C-1)) begin
                        desb = 1'b1;
                        y_int = {C{1'b0}} + e_reg[C-2:0];
                    end else begin
                        y_int = acc[W_C-1:W] + (re_en ? 2'd2 * y_reg[W-1:0] - y_reg[W-2:0] : y_reg[W-1:0]);
                    end
                end
            end
        endcase
    end

endmodule
