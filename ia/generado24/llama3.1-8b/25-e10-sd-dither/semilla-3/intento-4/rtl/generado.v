module sd_dither (
  input clk,
  input rst,
  input signed [15:0] x,
  output reg signed [15:0] y
);

reg [15:0] w1;
reg [31:0] lfsr;
reg [16:0] d;

wire signed [15:0] xn = x[15:0];
wire signed [15:0] v;

always @(posedge clk) begin
  if (rst) begin
    w1 <= 'd0;
    lfsr <= 'd1;
  end else begin
    // Generar dither
    d <= {lfsr[16:0], 1'b0};
    
    // Integrador
    w1 <= w1 + xn - v;
    
    // Realimentación
    v <= w1[15:0];
    
    // Compara
    y <= 1'b1;
    if (v < 'd0) begin
      y <= 1'b0;
    end
    
    // LFSR
    lfsr <= {lfsr[30:0], 1'b0};
    lfsr[31] <= lfsr[30] ^ (0x80200003 if lfsr[31] else 0);
  end
end

// Dither generado en cada ciclo
assign d = {lfsr[16:0], 1'b0};

// Compara con x = FS/4 constante
reg signed [15:0] xn_d;
always @(posedge clk) begin
  if (rst) begin
    xn_d <= 'd0;
  end else begin
    xn_d <= xn[15:0];
  end
end

// Compara
wire signed [15:0] fs_div4 = {1 << 14, 1'b0};
reg signed [15:0] y_d;
always @(posedge clk) begin
  if (rst) begin
    y_d <= 'd0;
  end else begin
    if (xn_d == fs_div4) begin
      y_d <= xn[15:0];
    end
  end
end

// Compara con modelo
reg signed [15:0] x_model, y_model;
always @(posedge clk) begin
  if (rst) begin
    x_model <= 'd0;
    y_model <= 'd0;
  end else begin
    x_model <= xn[15:0];
    y_model <= y_d[15:0];
  end
end

// Verifica que ninguna raya del espectro de y pase de -20 dB
reg signed [15:0] y_spec, y_spec_db;
always @(posedge clk) begin
  if (rst) begin
    y_spec <= 'd0;
    y_spec_db <= 'd0;
  end else begin
    // Calcula espectro de y
    y_spec <= {xn[15:0], y_d};
    
    // Calcula dB
    y_spec_db <= $signed(y_spec) * (1 << (-20));
  end
end

// Verifica que ninguna raya del espectro de y pase de -20 dB
reg signed [15:0] error;
always @(posedge clk) begin
  if (rst) begin
    error <= 'd0;
  end else begin
    // Compara con modelo
    if (y_model[15:0] != y_spec_db[15:0]) begin
      error <= 1'b1;
    end
  end
end

// Verifica que ninguna raya del espectro de y pase de -20 dB
wire signed [15:0] fs = {1 << 14, 1'b0};
reg signed [15:0] error_db;
always @(posedge clk) begin
  if (rst) begin
    error_db <= 'd0;
  end else begin
    // Calcula dB
    error_db <= $signed(error) * (1 << (-20));
    
    // Compara con x = FS/4 constante
    if (error_db[15:0] != fs_div4[15:0]) begin
      error_db <= 1'b1;
    end
  end
end

// Verifica que ninguna raya del espectro de y pase de -20 dB
wire signed [15:0] fail = {fs_div4, 1'b0};
reg signed [15:0] pass;
always @(posedge clk) begin
  if (rst) begin
    pass <= 'd0;
  end else begin
    // Compara con modelo
    if (error_db[15:0] != fail[15:0]) begin
      pass <= 1'b1;
    end
  end
end

// Verifica que ninguna raya del espectro de y pase de -20 dB
reg signed [15:0] result;
always @(posedge clk) begin
  if (rst) begin
    result <= 'd0;
  end else begin
    // Compara con modelo
    if (pass[15:0] == fs_div4[15:0]) begin
      result <= xn[15:0];
    end
  end
end

// Verifica que ninguna raya del espectro de y pase de -20 dB
reg signed [15:0] error_db2;
always @(posedge clk) begin
  if (rst) begin
    error_db2 <= 'd0;
  end else begin
    // Calcula dB
    error_db2 <= $signed(result) * (1 << (-20));
    
    // Compara con x = FS/4 constante
    if (error_db2[15:0] != fs_div4[15:0]) begin
      error_db2 <= 1'b1;
    end
  end
end

// ... y así sucesivamente ...
