module fir_axi (
    input wire clk,
    input wire rst_n,
    input wire [15:0] x,
    input wire x_val,
    output reg [15:0] y,
    output reg y_val,
    input wire s_axis_x_tvalid,
    output reg s_axis_x_tready,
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
        end else if (s_axis_x_tvalid && m_axis_y_tready) begin
            for (int i = 0; i < N; i = i + 1) begin
                x_fifo[i][15:0] <= x;
            end
            s_axis_x_tready <= 1;
        end else if (m_axis_y_tready && s_axis_x_tvalid) begin
            s_axis_x_tready <= 0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            y_val <= 0;
        end else if (s_axis_x_tvalid && m_axis_y_tready) begin
            for (int i = 0; i < N; i = i + 1) begin
                y_reg[i] <= x_fifo[i];
            end
            y_val <= 1;
        end else begin
            y_val <= 0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_axis_y_tdata <= '0;
        end else if (y_val) begin
            for (int i = 0; i < N; i = i + 1) begin
                m_axis_y_tdata[WA - WC + i * WC -: WC] <= y_reg[i];
            end
            m_axis_y_tvalid <= 1;
        end else if (m_axis_y_tready && y_val) begin
            m_axis_y_tvalid <= 0;
        end
    end

endmodule
