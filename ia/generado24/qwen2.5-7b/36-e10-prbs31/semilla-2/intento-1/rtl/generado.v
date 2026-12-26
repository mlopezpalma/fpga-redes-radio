module envoltorio_prbs31 #(
    parameter N = 31,
    parameter T = 28,
    parameter W = 16
) (
    input wire clk,
    input wire rst,
    input wire gen_en,
    input wire [3:0] inyecta,
    output reg [15:0] gen,
    input wire chk_val,
    input wire [15:0] chk,
    output reg [15:0] err_pal,
    output reg [31:0] errores
);
    import prbs36c #(
        .N(N),
        .T(T),
        .W(W)
    ) as prbs;

    reg [15:0] state;
    integer i, j;
    reg [31:0] ones_count;
    reg [9:0] error_counter;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= 16'h0001;
            gen <= 16'h0000;
            err_pal <= 16'h0000;
            errores <= 32'h0000_0000;
            ones_count <= 32'h0000_0000;
            error_counter <= 10'h000;
        end else begin
            if (gen_en) begin
                state, gen = prbs.prbs(state);
            end
            if (chk_val && gen != chk) begin
                err_pal = gen ^ chk;
                for (i = 0; i < 4; i = i + 1) begin
                    if ({4{injecta[i]}} == err_pal) begin
                        errores[31 - j] <= 1;
                        error_counter <= error_counter + 1;
                        break;
                    end
                end
            end
            ones_count <= ones_count + state[15:0];
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            j <= 0;
        end else begin
            if (error_counter == 10'h400) begin
                $display("Error rate: %f%%", (ones_count / 2000.0) * 100);
                $finish;
            end
        end
    end
endmodule

module prbs36c #(
    parameter N = 31,
    parameter T = 28,
    parameter W = 16
) (
    input wire clk,
    input wire rst,
    input wire gen_en,
    output reg [15:0] state
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= N;
        end else if (gen_en) begin
            state <= {state[W-1:0], state[T-1:W]};
        end
    end
endmodule

