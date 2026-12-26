module ddc1(
    input  wire clk,
    input  wire rst,
    input  wire [31:0] fcw,
    input  wire b,

    output reg signed [WM-1:0] y_i,
    output reg signed [WM-1:0] y_q,

    output reg signed [WA-1:0] y_val
);

// Reutilización del modelo de NCO (43a)
wire signed [WA-1:0] s_;
wire signed [WA-1:0] c_;

NCO nco(
    .clk(clk),
    .rst(rst),
    .fcw(fcw),

    .s(s_),
    .c(c_)
);

// Reutilización del modelo de CIC (29a)
wire signed [WM-1:0] ci;
wire signed [WM-1:0] cq;

CIC cic(
    .clk(clk),
    .rst(rst),
    .mi({{WM{1'b0}}, s_}),
    .mq({{WM{1'b0}}, c_}),

    .ci(ci),
    .cq(cq)
);

// Reutilización del modelo de FIR (26a)
wire signed [WA-1:0] y;

FIR fir(
    .clk(clk),
    .rst(rst),
    .ci({{WM{1'b0}}, ci}),
    .cq({{WM{1'b0}}, cq}),

    .y(y)
);

// Mezclador
assign y_i = (b == 1'b1) ? -{{WA-1{c_}} : {{WA-1{4'd0}}} : {{WA-1{4'd0}}} + c_;
assign y_q = (b == 1'b1) ? {{WA-1{4'd0}}} + s_ : -{{WA-1{s_}};

// Salida
always @(posedge clk or posedge rst)
begin
    if (rst)
        y_val <= 'h0;
    else
        y_val <= {{WA{y[WM-1]}, y}};
end

endmodule
