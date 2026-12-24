module axi_lite_mac #(
  parameter AW = 5
) (
  input  wire   clk,
  input  wire   rst,

  // Maestro AXI4-Lite
  output logic s_axi_awvalid,
  input  logic  s_axi_awready,
  output logic s_axi_wvalid,
  input  logic  s_axi_wready,
  output logic s_axi_bvalid,
  input  logic  s_axi_bready,
  output logic s_axi_arvalid,
  input  logic  s_axi_arready,
  output logic s_axi_rvalid,
  input  logic  s_axi_rready,

  // Esclavo AXI4-Lite
  input  logic [AW-1:0] s_axi_awaddr,
  input  logic        s_axi_awprot,
  input  logic        s_axi_awvalid,
  output logic        s_axi_awready,
  input  logic [31:0] s_axi_wdata,
  input  logic [3:0]  s_axi_wstrb,
  input  logic        s_axi_wvalid,
  output logic        s_axi_wready,
  output logic [1:0]  s_axi_bresp,
  input  logic        s_axi_bvalid,
  output logic        s_axi_bready,
  input  logic [31:0] s_axi_araddr,
  input  logic        s_axi_arprot,
  input  logic        s_axi_arvalid,
  output logic        s_axi_arready,
  output logic [31:0] s_axi_rdata,
  output logic [1:0]  s_axi_rresp,
  input  logic        s_axi_rvalid,
  output logic        s_axi_rready
);

// Registros internos
reg [AW-1:0] aw_addr_reg;
reg [31:0] w_data_reg;
reg [3:0]  w_strb_reg;
reg [31:0] a_reg, b_reg;
reg [15:0] acc_reg, n_reg;

always @(posedge clk) begin
  if (rst) begin
    aw_addr_reg <= '0;
    w_data_reg <= '0;
    w_strb_reg <= '0;
    a_reg <= '0;
    b_reg <= '0;
    acc_reg <= '0;
    n_reg <= '0;
  end else begin
    if (s_axi_awvalid && s_axi_awready) begin
      aw_addr_reg <= s_axi_awaddr;
    end
    if (s_axi_wvalid && s_axi_wready) begin
      w_data_reg <= s_axi_wdata;
      w_strb_reg <= s_axi_wstrb;
    end
  end
end

// Mapeo de direcciones
localparam ID = 'h13A00100;

always @(posedge clk) begin
  case (aw_addr_reg[2:0])
    'h0: begin
      // ID
      s_axi_rdata <= ID;
    end
    'h4: begin
      // CTRL
      if (s_axi_wvalid && s_axi_wready) begin
        case (w_data_reg[1:0])
          2'd0: begin
            acc_reg <= '0;
            n_reg <= '0;
          end
          2'd1: begin
            acc_reg <= '0;
            n_reg <= '0;
          end
          default: begin
            // No hacer nada
          end
        endcase
      end
    end
    'h8: begin
      // A
      a_reg <= w_data_reg & ~w_strb_reg;
    end
    'hc: begin
      // B (con WSTRB)
      b_reg <= w_data_reg & ~w_strb_reg;
    end
    'h10: begin
      // PROD = A*B con signo
      s_axi_rdata <= (a_reg * b_reg >> 16) & MASCARA;
    end
    'h14: begin
      // ACC
      s_axi_rdata <= acc_reg;
    end
    'h18: begin
      // N
      s_axi_rdata <= n_reg;
    end
    default: begin
      // SLVERR
      s_axi_bresp <= 2'd1;
    end
  endcase
end

// Escribir en 3 ciclos y leer en 2 con un maestro que no espera
always @(posedge clk) begin
  if (rst) begin
    s_axi_awvalid <= '0;
    s_axi_wvalid <= '0;
    s_axi_arvalid <= '0;
  end else begin
    if (!s_axi_awready && !s_axi_wready) begin
      s_axi_awvalid <= '1;
      s_axi_wvalid <= '1;
    end else if (s_axi_awvalid && s_axi_awready) begin
      s_axi_awvalid <= '0;
      s_axi_wvalid <= '1;
    end else if (s_axi_wvalid && s_axi_wready) begin
      s_axi_wvalid <= '0;
      s_axi_arvalid <= '1;
    end else if (s_axi_arvalid && s_axi_arready) begin
      s_axi_arvalid <= '0;
      s_axi_rvalid <= '1;
    end
  end
end

// READY solo depende de biestables
always @(posedge clk) begin
  case (aw_addr_reg[2:0])
    'h4, 'hc: begin
      // CTRL y B con WSTRB
      s_axi_arready <= '1;
    end
    default: begin
      // No hacer nada
    end
  endcase
end

// Módulo de multiplicación acumuladora (MAC)
reg [15:0] acc;

always @(posedge clk) begin
  if (aw_addr_reg[2:0] == 'h4 && s_axi_wvalid && s_axi_wready) begin
    case (w_data_reg[1:0])
      2'd0: begin
        // Borrar ACC y N
        acc <= '0;
        n <= '0;
      end
      2'd1: begin
        // Acumular A*B con signo en ACC y contar en N
        acc <= (acc + (a_reg * b_reg >> 16) & MASCARA);
        n <= (n + 1) & MASCARA;
      end
      default: begin
        // No hacer nada
      end
    endcase
  end
end

// Modelo de referencia para las pruebas
localparam OKAY = 0, SLVERR = 2;

function [31:0] con_signo16(input [15:0] v);
  return (v & ~16'h8000) + ((v >> 16) << 16);
endfunction

function [3:0] mascara_bytes(input [3:0] strb);
  return {4{strb[0]}};
endfunction
