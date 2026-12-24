module axi_lite_mac #(parameter AW=5) (
    input wire clk,
    input wire rst,
    input wire [31:0] s_axi_awaddr,
    output reg [2:0] s_axi_awready,
    input wire [31:0] s_axi_wdata,
    input wire [3:0] s_axi_wstrb,
    output reg [1:0] s_axi_bresp,
    output reg s_axi_bvalid,
    input wire s_axi_bready,
    input wire [31:0] s_axi_araddr,
    output reg [2:0] s_axi_arready,
    output reg [31:0] s_axi_rdata,
    output reg [1:0] s_axi_rresp,
    output reg s_axi_rvalid,
    input wire s_axi_rready
);
    typedef enum {IDLE, AWREADY, WREADY, BVALID, ARREADY, RVALID} state_t;
    reg [2:0] state, next_state;
    reg [31:0] acc, a, b, n, prod;
    reg [15:0] a_s, b_s;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s_axi_awready <= 0;
            s_axi_wready <= 0;
            s_axi_bresp <= 2'b00;
            s_axi_bvalid <= 0;
            s_axi_arready <= 0;
            s_axi_rdata <= 32'h0000_0000;
            s_axi_rresp <= 2'b00;
            s_axi_rvalid <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (s_axi_awaddr == 4'd0) begin
                        s_axi_awready <= 1;
                        next_state <= AWREADY;
                    end
                    if (s_axi_araddr == 4'd0) begin
                        s_axi_arready <= 1;
                        next_state <= ARREADY;
                    end
                end
                AWREADY: begin
                    if (s_axi_awvalid & s_axi_wvalid) begin
                        a_s[15] <= s_axi_wdata[31];
                        b_s[15] <= s_axi_wdata[31];
                        s_axi_bresp <= 2'b00;
                        s_axi_bvalid <= 1;
                        next_state <= BVALID;
                    end else if (s_axi_awvalid) begin
                        a_s <= {a_s, s_axi_wdata[31:16]};
                        b_s <= {b_s, s_axi_wdata[15:0]};
                        s_axi_bresp <= 2'b00;
                        s_axi_bvalid <= 1;
                        next_state <= BVALID;
                    end else begin
                        s_axi_awready <= 0;
                        next_state <= IDLE;
                    end
                end
                WREADY: begin
                    if (s_axi_wstrb[3] & ~a_s[15]) a_s[15] <= s_axi_wdata[31];
                    if (s_axi_wstrb[2] & ~a_s[7]) a_s[7] <= s_axi_wdata[24];
                    if (s_axi_wstrb[1] & ~a_s[3]) a_s[3] <= s_axi_wdata[16];
                    if (s_axi_wstrb[0] & ~a_s[0]) a_s[0] <= s_axi_wdata[8];
                    if (s_axi_wstrb[3] & ~b_s[15]) b_s[15] <= s_axi_wdata[31];
                    if (s_axi_wstrb[2] & ~b_s[7]) b_s[7] <= s_axi_wdata[24];
                    if (s_axi_wstrb[1] & ~b_s[3]) b_s[3] <= s_axi_wdata[16];
                    if (s_axi_wstrb[0] & ~b_s[0]) b_s[0] <= s_axi_wdata[8];
                    s_axi_bresp <= 2'b00;
                    s_axi_bvalid <= 1;
                    next_state <= BVALID;
                end
                BVALID: begin
                    if (s_axi_bready) begin
                        s_axi_bvalid <= 0;
                        next_state <= IDLE;
                    end else begin
                        s_axi_awready <= 0;
                        next_state <= AWREADY;
                    end
                end
                ARREADY: begin
                    if (s_axi_arvalid) begin
                        a_s <= {a, 16'b0};
                        b_s <= {b, 16'b0};
                        s_axi_rdata[31:16] <= prod;
                        s_axi_rdata[15:0] <= acc;
                        s_axi_rresp <= 2'b00;
                        s_axi_rvalid <= 1;
                        next_state <= RVALID;
                    end else begin
                        s_axi_arready <= 0;
                        next_state <= IDLE;
                    end
                end
                RVALID: begin
                    if (s_axi_rready) begin
                        s_axi_rvalid <= 0;
                        next_state <= IDLE;
                    end else begin
                        a_s[15] <= {a_s[31], a_s[14:0]};
                        b_s[15] <= {b_s[31], b_s[14:0]};
                        n <= n + 1;
                        acc <= acc + prod;
                        s_axi_rdata[31:16] <= {a_s[7], a_s[15]};
                        s_axi_rdata[15:0] <= {b_s[7], b_s[15]};
                        s_axi_rresp <= 2'b00;
                        next_state <= RVALID;
                    end
                end
            endcase
        end
    end

    always @(posedge clk) begin
        state <= next_state;
    end
endmodule
