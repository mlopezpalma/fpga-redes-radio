module uart_par(
  input wire clk,
  input wire rst,
  input wire [7:0] tx_dato,
  input wire tx_val,
  output reg tx_listo,
  output reg txd,
  input wire rxd,
  output reg rx_dato[7:0],
  output reg rx_val,
  output reg rx_err,
  output reg rx_err_par
);

// Constantes
localparam F_CLK = 27_000_000;
localparam BAUD = 115_200;
localparam OS = 16;
localparam ACC = 16;

// Registros
reg [OS-1:0] cnt;
reg [ACC-1:0] tx_cnt, rx_cnt;
reg [7:0] tx_buffer[2];
reg [7:0] rx_buffer[2];

// Funciones de paridad
function bit parity (input [7:0] dato);
  return ~dato[0] & dato[1] & dato[2] & dato[3] & ~dato[4] & dato[5] & ~dato[6] & dato[7];
endfunction

// Función de envío
task enviar (input [7:0] dato);
  tx_buffer[0] = dato;
  tx_cnt <= 0;
  txd <= 1'b0;
endtask

// Función de recepción
task recibir ();
  rx_dato <= {8'h00, 8'h00};
  rx_val <= 1'b0;
  rx_err <= 1'b0;
  rx_err_par <= 1'b0;
  txd <= 1'b0;
endtask

// Función de procesamiento
task procesar ();
  case (rx_cnt)
    0: begin // Sync word
      if (~rxd) begin
        rx_cnt <= 1;
      end else begin
        rx_err <= 1'b1;
      end
    end
    1: begin // Paridad
      if (~rxd) begin
        rx_cnt <= 2;
      end else begin
        rx_err_par <= 1'b1;
        rx_cnt <= 0;
      end
    end
    default: begin // Datos
      rx_dato[rx_cnt] <= rxd;
      if (rx_cnt == OS-1) begin
        rx_val <= 1'b1;
        if (parity(rx_dato) != parity(tx_buffer[0])) begin
          rx_err_par <= 1'b1;
        end else begin
          rx_err <= 1'b0;
          rx_err_par <= 1'b0;
        end
      end else if (rx_cnt == OS-2) begin
        tx_listo <= 1'b1;
      end
    end
  endcase
endtask

// Comportamiento del módulo
always @(posedge clk) begin
  if (rst) begin
    cnt <= 0;
    tx_cnt <= 0;
    rx_cnt <= 0;
    txd <= 1'b0;
    tx_listo <= 1'b0;
    rx_val <= 1'b0;
    rx_err <= 1'b0;
    rx_err_par <= 1'b0;
  end else begin
    cnt <= cnt + 1;
    if (cnt == F_CLK / BAUD) begin
      cnt <= 0;
      if (tx_val) begin
        enviar(tx_dato);
      end
      if (rx_cnt != OS-2) begin
        recibir();
      end
    end else if (cnt == F_CLK / BAUD * 16) begin
      cnt <= 0;
      procesar();
    end
  end
end

// Comportamiento del envío
always @(posedge clk) begin
  if (tx_cnt != OS-2) begin
    txd <= tx_buffer[0][7];
  end else if (tx_cnt == OS-1) begin
    enviar(tx_dato);
    tx_listo <= 1'b0;
  end
end

// Comportamiento de la recepción
always @(posedge clk) begin
  if (rx_cnt != OS-2) begin
    rx_dato[7] <= rxd;
  end else if (rx_cnt == OS-1) begin
    recibir();
  end
end

// Comportamiento de la paridad
always @(posedge clk) begin
  if (rx_err_par) begin
    rx_dato[7] <= 8'h00;
    rx_val <= 1'b0;
    rx_cnt <= 0;
  end
end

// Asignación del índice a rx_dato en el comportamiento de la recepción
always @(posedge clk) begin
  if (rx_cnt != OS-2 && rx_cnt < OS) begin
    rx_dato[rx_cnt] <= rxd;
  end
end

endmodule
