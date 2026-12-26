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
        int len_w, len_r, dir_w, dir_r;

        if (awvalid && awready) begin
            len_w = awlen;
            dir_w = awaddr;
            for (int i = 0; i < len_w + 1; i++) begin
                memoria[dir_w] <= wdata;
                strobe[dir_w] <= wstrb;
                if (dir_w >= PAL) begin
                    slvrrr <= 1;
                    bvalid <= 0;
                end else begin
                    dir_w = dir_w + (i * (1 << awburst));
                end

                if (i == len_w) begin
                    bvalid <= 1;
                    rresp <= OKAY;
                end
            end
        end else if (arvalid && arready) begin
            len_r = arlen;
            dir_r = araddr;
            for (int i = 0; i < len_r + 1; i++) begin
                reg [3:0]   s = strobe[dir_r];
                rdata[3*i+2:3*i] <= memoria[dir_r][31:24];
                rdata[3*i+1:3*i] <= memoria[dir_r][23:16];
                rdata[3*i  :3*i] <= memoria[dir_r][15:8];

                if (dir_r >= PAL) begin
                    slvrrr <= 1;
                    rvalid <= 0;
                end else begin
                    dir_r = dir_r + (i * (1 << arburst));
                end

                if (i == len_r) begin
                    rvalid <= 1;
                    rresp <= OKAY;
                end
            end
        end else if (awvalid && awready || arvalid && arready) begin
            len_w = awlen;
            dir_w = awaddr;

            len_r = arlen;
            dir_r = araddr;

            for (int i = 0; i < len_w + 1; i++) begin
                memoria[dir_w] <= wdata;
                strobe[dir_w] <= wstrb;

                if (dir_w >= PAL) begin
                    slvrrr <= 1;
                    bvalid <= 0;
                end else begin
                    dir_w = dir_w + (i * (1 << awburst));
                end

                for (int j = 0; j < len_r + 1; j++) begin
                    reg [3:0]   s = strobe[dir_r];
                    rdata[3*j+2:3*j] <= memoria[dir_r][31:24];
                    rdata[3*j+1:3*j] <= memoria[dir_r][23:16];
                    rdata[3*j  :3*j] <= memoria[dir_r][15:8];

                    if (dir_r >= PAL) begin
                        slvrrr <= 1;
                        rvalid <= 0;
                    end else begin
                        dir_r = dir_r + (j * (1 << arburst));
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
