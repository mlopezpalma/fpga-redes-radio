module axi_mem_solapado #(
    parameter DW=32,
    parameter AW=16,
    parameter IDW=4,
    parameter PAL=256
) (
    input wire clk,
    input wire rst_n,
    input wire [IDW-1:0] awid,
    output wire [IDW-1:0] awready,
    input wire [AW-1:0] awaddr,
    input wire [3:0] awlen,
    input wire [2:0] awsize,
    input wire [2:0] awburst,
    input wire [DW-1:0] wdata,
    input wire [DW/8-1:0] wstrb,
    output wire [IDW-1:0] bid_out,
    output wire [1:0] bresp_out,
    input wire bvalid,
    output wire bready,
    output wire [DW-1:0] rdata_out,
    output wire [1:0] rresp_out,
    input wire arid,
    output wire [IDW-1:0] arready,
    input wire [AW-1:0] araddr,
    input wire [3:0] arlen,
    input wire [2:0] arsize,
    input wire [2:0] arburst,
    output wire [DW-1:0] rdata_in,
    output wire [IDW-1:0] rid_out,
    output wire rvalid_out
);

    parameter NB = 4;
    localparam AWBUS = (AW + 3) / 4;

    typedef enum { IDLE, ADDR, DATA, BRESP } state_t;
    reg [IDW-1:0] state;
    reg [AWBUS-1:0] addr_reg;
    reg [32-1:0] len_reg;
    reg [2:0] size_reg;
    reg [2:0] burst_reg;

    wire [DW-1:0] wdata_in = wdata;
    wire [DW/8-1:0] wstrb_in = wstrb;

    reg [32-1:0] awaddr_out;
    reg [3:0] awlen_out;
    reg [2:0] awsize_out;
    reg [2:0] awburst_out;
    wire [IDW-1:0] bid_out;
    wire [1:0] bresp_out;

    reg [AWBUS-1:0] araddr_out;
    reg [3:0] arlen_out;
    reg [2:0] arsize_out;
    reg [2:0] arburst_out;
    wire [IDW-1:0] rid_out;
    wire rvalid_out;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            awaddr_out <= 0;
            awlen_out <= 0;
            awsize_out <= 0;
            awburst_out <= 0;
            bid_out <= 0;
            bresp_out <= 0;
            araddr_out <= 0;
            arlen_out <= 0;
            arsize_out <= 0;
            arburst_out <= 0;
            rid_out <= 0;
            rvalid_out <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (awvalid && awready) begin
                        state <= ADDR;
                        awaddr_out <= awaddr;
                        awlen_out <= awlen;
                        awsize_out <= awsize;
                        awburst_out <= awburst;
                        bid_out <= 0;
                        bresp_out <= 0;
                    end
                end
                ADDR: begin
                    if (awready) begin
                        state <= DATA;
                        addr_reg <= awaddr;
                        len_reg <= awlen;
                        size_reg <= awsize;
                        burst_reg <= awburst;
                    end
                end
                DATA: begin
                    if (bvalid && bready) begin
                        bid_out <= awid;
                        bresp_out <= 0;
                        state <= IDLE;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rvalid_out <= 0;
            rid_out <= 0;
            araddr_out <= 0;
            arlen_out <= 0;
            arsize_out <= 0;
            arburst_out <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (arvalid && arready) begin
                        state <= ADDR;
                        araddr_out <= araddr;
                        arlen_out <= arlen;
                        arsize_out <= arsize;
                        arburst_out <= arburst;
                        rid_out <= 0;
                        rvalid_out <= 0;
                    end
                end
                ADDR: begin
                    if (arready) begin
                        state <= DATA;
                        addr_reg <= araddr;
                        len_reg <= arlen;
                        size_reg <= arsize;
                        burst_reg <= arburst;
                    end
                end
                DATA: begin
                    rvalid_out <= 1;
                    rid_out <= arid;
                    if (rready) begin
                        state <= IDLE;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end

endmodule
