module fir_axi (
    input wire clk,
    input wire rst_n,
    input wire [15:0] x,
    input wire x_val,
    output reg [15:0] y,
    output reg y_val,
    input wire s_axis_x_tvalid,
    output wire s_axis_x_tready,
    output reg [34:0] m_axis_y_tdata,
    output reg m_axis_y_tvalid,
    input wire m_axis_y_tready
);
    localparam N = 41;
    localparam WX = 16;
    localparam WC = 18;
    localparam FRAC = 17;
    localparam WA = 34;
    localparam WO = 16;

    reg [N-1:0] x_fifo [15:0];
    reg [WO-1:0] y_reg [15:0];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s_axis_x_tready <= 0;
        end else begin
            s_axis_x_tready <= (x_fifo[15:0] !== '0) ? 1'b0 : 1'b1;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            y_val <= 0;
        end else if (s_axis_x_tvalid && m_axis_y_tready) begin
            y_reg <= {x_fifo};
            y_val <= 1;
        end else begin
            y_val <= 0;
        end
    end

    assign m_axis_y_tdata = {{(WA-WO){y_reg[0][WO-1]}}, y_reg[0]};
    assign m_axis_y_tvalid = (x_fifo[15:0] !== '0) ? 1'b1 : 1'b0;

endmodule
