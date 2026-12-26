module axi_lite_ciclos (
    input  wire clk,
    input  wire rst,
    // Maestro AXI4-Lite
    output reg [31:0] s_axi_awaddr,
    output reg [2:0]   s_axi_awprot, 
    output reg         s_axi_awvalid,
    input  wire        s_axi_awready,
    output reg [31:0] s_axi_wdata,
    output reg [3:0]   s_axi_wstrb,
    output reg         s_axi_wvalid,
    input  wire        s_axi_wready,
    input  wire [31:0] s_axi_bresp, 
    input  wire        s_axi_bvalid,
    output reg         s_axi_araddr,
    output reg [2:0]   s_axi_arprot, 
    output reg         s_axi_arvalid,
    input  wire        s_axi_arready,
    input  wire [31:0] s_axi_rdata, 
    input  wire [1:0]  s_axi_rresp,
    input  wire        s_axi_rvalid
);

// Registros del periférico
reg [31:0] ctrl;
reg [31:0] a;
reg [31:0] b;
reg [31:0] prod;
reg [31:0] acc;
reg [31:0] n;
wire [31:0] ciclos;

// Contador de ciclos
reg [31:0] cnt;
assign cnt = cnt + 1'd1;

// Mapeo del periférico
parameter ID = 32'h13A00100,
           CTRL = 32'h0004,
           A = 32'h0008,
           B = 32'h000C,
           PROD = 32'h0010,
           ACC = 32'h0014,
           N = 32'h0018,
           CICLOS = 32'h001C;

// Acceso a los registros
assign s_axi_awaddr = (s_axi_araddr == ID) ? CTRL : A;
always @(posedge clk)
begin
    if (rst)
        cnt <= 0;
    else if (s_axi_araddr == CICLOS)
        ciclos <= cnt;
end

// Controlador de escritura en CICLOS
always @(posedge clk)
begin
    if (rst)
        s_axi_bvalid <= 1'b0;
    else if (s_axi_awaddr == CICLOS && s_axi_wvalid)
        s_axi_bresp <= 2'd1; // SLVERR
end

// Controlador de escritura en los demás registros
always @(posedge clk)
begin
    if (rst)
        ctrl <= 0;
    else if (s_axi_awaddr == CTRL && s_axi_wvalid)
        ctrl <= s_axi_wdata[3:0];
    else if (s_axi_awaddr == A && s_axi_wvalid)
        a <= s_axi_wdata;
    else if (s_axi_awaddr == B && s_axi_wstrb && s_axi_wvalid)
        b <= {s_axi_wstrb, s_axi_wdata};
end

// Controlador de lectura en los demás registros
always @(posedge clk)
begin
    if (rst)
        prod <= 0;
    else if (s_axi_araddr == PROD && s_axi_rvalid)
        prod <= ciclos;
    else if (s_axi_araddr == ACC && s_axi_rvalid)
        acc <= a + b * n;
end

// Controlador de lectura en CICLOS
always @(posedge clk)
begin
    if (rst)
        s_axi_rdata <= 0;
    else if (s_axi_araddr == CICLOS && s_axi_rvalid)
        s_axi_rdata <= ciclos;
end

// Controlador de lectura en N
always @(posedge clk)
begin
    if (rst)
        n <= 0;
    else if (s_axi_araddr == N && s_axi_rvalid)
        n <= prod;
end

endmodule
