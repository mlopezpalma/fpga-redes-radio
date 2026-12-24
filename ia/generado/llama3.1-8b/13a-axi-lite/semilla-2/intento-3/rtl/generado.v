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
    if (s_axi_awvalid) begin
      aw_addr_reg <= s_axi_awaddr;
      s_axi_awready <= 1'b1;
    end else begin
      s_axi_awready <= 1'b0;
    end

    if (s_axi_wvalid) begin
      w_data_reg <= s_axi_wdata;
      w_strb_reg <= s_axi_wstrb;
      s_axi_wready <= 1'b1;
    end else begin
      s_axi_wready <= 1'b0;
    end

    case (aw_addr_reg[2:0])
      'h0: begin
        // ID
        s_axi_rdata <= 'h13A00100;
        s_axi_rvalid <= 1'b1;
      end
      'h4: begin
        // CTRL
        if (s_axi_wvalid) begin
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
        s_axi_rvalid <= 1'b1;
      end
      'h14: begin
        // ACC
        s_axi_rdata <= acc_reg;
        s_axi_rvalid <= 1'b1;
      end
      'h18: begin
        // N
        s_axi_rdata <= n_reg;
        s_axi_rvalid <= 1'b1;
      end
      default: begin
        // SLVERR
        s_axi_bresp <= 2'd1;
      end
    endcase

    if (s_axi_arvalid) begin
      s_axi_arready <= 1'b1;
    end else begin
      s_axi_arready <= 1'b0;
    end

    if (s_axi_rvalid) begin
      s_axi_rready <= 1'b1;
    end else begin
      s_axi_rready <= 1'b0;
    end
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
