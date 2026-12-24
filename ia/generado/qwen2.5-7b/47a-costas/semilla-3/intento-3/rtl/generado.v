module costas #(parameter W=12, parameter GP=14, parameter GI=8) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] qpsk_i,
    input wire [W-1:0] qpsk_q,
    output reg [W+15:0] sal_i,
    output reg [W+15:0] sal_q,
    output reg [GP-1:0] err,
    input wire [31:0] fcw_r
);
    // NCO instance
    nco #(.N(32), .P(12), .A(8)) nco_inst (
        .clk(clk),
        .rst(rst),
        .fcw(fcw_r[15:4]),  // Pruning 4 high bits of the expression.
        .cos(pi_cos),
        .sen(pi_sen)
    );

    reg [W-1:0] ent_cos;
    reg [W-1:0] ent_sen;

    // Etapa 1: cuatro productos
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ent_cos <= 0;
            ent_sen <= 0;
        end else begin
            ent_cos <= qpsk_i * pi_cos;
            ent_sen <= qpsk_q * pi_sen;
        end
    end

    // Etapa 2: sal_i y sal_q
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sal_i <= 0;
            sal_q <= 0;
        end else begin
            sal_i <= {ent_cos[W+15:W], ent_cos[W-1:0]};
            sal_q <= {ent_sen[W+15:W], ent_sen[W-1:0]};
        end
    end

    // Etapa 3: err
    reg [GP-1:0] err_r;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            err <= 0;
            err_r <= 0;
        end else begin
            err_r <= {sal_i[W+15], sal_i[W-1:0]};
            err <= sgn(sal_i) * sal_q - qpsk * sgn(sal_q) * sal_i;
        end
    end

    // Etapa 4: frec y fcw_r
    reg [GP+GI-1:0] frec;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            frec <= 0;
        end else begin
            frec <= {err_r[GP-1], err_r[GP-2:0]} + {qpsk * sgn(sal_q), qpsk * sal_i, freq};
        end
    end

    assign fcw_r = {frec[GP+GI-1:GP], frec[GP-1:0]};

    // SGN function
    function automatic [7:0] sgn(input [7:0] x);
        if (x == 8'h0) begin
            return 8'h1;
        end else if (x > 0) begin
            return 8'h1;
        end else begin
            return 8'hFF;
        end
    endfunction

endmodule

// NCO module
module nco #(parameter N=32, parameter P=16, parameter A=8) (
    input wire clk,
    input wire rst,
    input wire [P-1:0] fcw,
    output reg [N-1:0] cos,
    output reg [N-1:0] sen
);
    // NCO implementation here
endmodule
