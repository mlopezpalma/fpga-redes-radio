module fir_axi (
    input wire clk,
    input wire rst_n,
    input wire [15:0] x,
    input wire x_val,
    output reg [15:0] y,
    output reg y_val,
    input wire s_axis_x_tvalid,
    output wire s_axis_x_tready,
    output wire [31:0] m_axis_y_tdata,
    output reg m_axis_y_tvalid,
    input wire m_axis_y_tready
);
    localparam N = 41;
    localparam WX = 16;
    localparam WC = 18;
    localparam FRAC = 17;
    localparam WA = 34;
    localparam WO = 16;

    wire [WA-1:0] aclk;
    reg rst_nucleo;
    assign rst_nucleo = ~rst_n;

    fir_ts #(
        .N(N),
        .WX(WX),
        .WC(WC),
        .FRAC(FRAC),
        .WA(WA),
        .WO(WO)
    ) fir (
        .clk(aclk),
        .rst(rst_nucleo),
        .x(x),
        .x_val(s_axis_x_tvalid & s_axis_x_tready),
        .y(y),
        .y_val(m_axis_y_tvalid)
    );

    // FIFO de 16 palabras a la salida
    reg [WO-1:0] y_reg;
    reg y_reg_valid;
    always @(posedge clk or negedge rst_n) begin
        if (~rst_n) begin
            y_reg <= 0;
            y_reg_valid <= 0;
        end else if (m_axis_y_tvalid & m_axis_y_tready) begin
            y_reg <= y;
            y_reg_valid <= 1;
        end else if (s_axis_x_tvalid & s_axis_x_tready) begin
            y_reg_valid <= 0;
        end
    end

    assign y_val = y_reg_valid;
    assign m_axis_y_tdata = {FRAC{y_reg[WO-1]}};
    assign m_axis_y_tvalid = (s_axis_x_tvalid & s_axis_x_tready) | y_reg_valid;

    // Control de creditos
    reg [15:0] x_count;
    always @(posedge clk or negedge rst_n) begin
        if (~rst_n) begin
            x_count <= 16'd0;
        end else if (x_val & s_axis_x_tready) begin
            x_count <= x_count - 16'd1;
        end else if (y_reg_valid) begin
            x_count <= x_count + 16'd1;
        end
    end

    assign s_axis_x_tready = (x_count < 16'd16);

endmodule
