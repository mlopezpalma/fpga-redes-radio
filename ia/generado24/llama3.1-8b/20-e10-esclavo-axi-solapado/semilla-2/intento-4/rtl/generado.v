module axi_mem_solapado(
    input  logic clk,
    input  logic rst,

    // señales de escritura
    input  logic awvalid,
    output logic awready,
    input  logic [AW-1:0] awaddr,
    input  logic [2:0]   awlen,
    input  logic         awburst,
    input  logic [7:0]   wdata,
    input  logic [3:0]   wstrb,
    input  logic         wlast,

    // señales de lectura
    output logic rvalid,
    output logic [IDW-1:0] rdata,
    output logic rresp,
    output logic rlast,

    // señales AXI4
    input  logic arvalid,
    output logic arready,
    input  logic [AW-1:0] araddr,
    input  logic [2:0]   arlen,
    input  logic         arburst,
    output logic bvalid,
    input  logic bready,

    // señales de error
    output logic slvrrr
);

// definición de constantes
localparam DW = 32;
localparam AW = 16;
localparam IDW = 4;
localparam PAL = 256;

reg [PAL-1:0] memoria[0:PAL-1];
reg [3:0]     strobe[0:PAL-1];

always @(posedge clk) begin
    if (rst) begin
        for (int i = 0; i < PAL; i++) begin
            memoria[i] <= 0;
            strobe[i] <= 0;
        end
    end else begin
        int len_w, len_r;

        if (awvalid && awready) begin
            len_w = awlen;
            for (int i = 0; i < len_w + 1; i++) begin
                memoria[awaddr + (i * (1 << awburst))] <= wdata;
                strobe[awaddr + (i * (1 << awburst))] <= wstrb;

                if (awaddr + (i * (1 << awburst)) >= PAL) begin
                    slvrrr <= 1;
                    bvalid <= 0;
                end else begin
                    len_w = i == len_w ? len_w : len_w + 1;
                end

                if (i == len_w) begin
                    bvalid <= 1;
                    rresp <= OKAY;
                end
            end
        end else if (arvalid && arready) begin
            len_r = arlen;
            for (int i = 0; i < len_r + 1; i++) begin
                reg [3:0]   s = strobe[araddr + (i * (1 << arburst))];
                rdata[3*i+2:3*i] <= memoria[araddr + (i * (1 << arburst))][31:24];
                rdata[3*i+1:3*i] <= memoria[araddr + (i * (1 << arburst))][23:16];
                rdata[3*i  :3*i] <= memoria[araddr + (i * (1 << arburst))][15:8];

                if (araddr + (i * (1 << arburst)) >= PAL) begin
                    slvrrr <= 1;
                    rvalid <= 0;
                end else begin
                    len_r = i == len_r ? len_r : len_r + 1;
                end

                if (i == len_r) begin
                    rvalid <= 1;
                    rresp <= OKAY;
                end
            end
        end else if (awvalid && awready || arvalid && arready) begin
            len_w = awlen;

            len_r = arlen;

            for (int i = 0; i < len_w + 1; i++) begin
                memoria[awaddr + (i * (1 << awburst))] <= wdata;
                strobe[awaddr + (i * (1 << awburst))] <= wstrb;

                if (awaddr + (i * (1 << awburst)) >= PAL) begin
                    slvrrr <= 1;
                    bvalid <= 0;
                end else begin
                    len_w = i == len_w ? len_w : len_w + 1;
                end

                for (int j = 0; j < len_r + 1; j++) begin
                    reg [3:0]   s = strobe[araddr + (j * (1 << arburst))];
                    rdata[3*j+2:3*j] <= memoria[araddr + (j * (1 << arburst))][31:24];
                    rdata[3*j+1:3*j] <= memoria[araddr + (j * (1 << arburst))][23:16];
                    rdata[3*j  :3*j] <= memoria[araddr + (j * (1 << arburst))][15:8];

                    if (araddr + (j * (1 << arburst)) >= PAL) begin
                        slvrrr <= 1;
                        rvalid <= 0;
                    end else begin
                        len_r = j == len_r ? len_r : len_r + 1;
                    end
                end

                if (i == len_w && j == len_r) begin
                    bvalid <= 1;
                    rvalid <= 1;
                    rresp <= OKAY;
                end
            end
        end
    end
end

// definición de constantes
localparam OKAY = 0;

endmodule
