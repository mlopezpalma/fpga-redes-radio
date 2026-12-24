module fifo_asincrona (
  input   wire wclk,
  input   wire wrst,
  output  reg esc,
  input   wire din_in,
  output  wire din_out,
  output  reg llenas,
  input   wire rclk,
  input   wire rrst,
  input   wire lee_in,
  output  wire lee_out,
  output  reg [7:0] dout_out,
  output  reg valido,
  output  reg vacia
);

reg [AW+1:0] be_gray, gl1_gray, gl2_gray;
reg [AW+1:0] bl_gray, ge1_gray, ge2_gray;

always @(posedge wclk or posedge wrst) begin
  if (wrst == 1'b1) begin
    be_gray <= '0;
    gl1_gray <= '0;
    gl2_gray <= '0;
    llenas <= '0;
  end else begin
    if (esc == 1'b1 && llenas == '0) begin
      mem[be % D] <= din_in;
    end
    be_gray <= {be_gray[AW], be};
    gl2_gray <= {gl2_gray[AW], gl2};
    llenas <= (gray(be_gray) == gray(gl2_gray)) ? 1'b1 : 1'b0;
    gl1_gray <= {gl1_gray[AW], gl1};
    gl2_gray <= {gl2_gray[AW], gl2};
  end
end

always @(posedge rclk or posedge rrst) begin
  if (rrst == 1'b1) begin
    bl_gray <= '0;
    ge1_gray <= '0;
    ge2_gray <= '0;
    valido <= '0;
    vacia <= 1'b1;
  end else begin
    if (lee_in == 1'b1 && vacia == '0) begin
      dout_out <= mem[bl % D];
    end
    bl_gray <= {bl_gray[AW], bl};
    ge2_gray <= {ge2_gray[AW], ge2};
    vacia <= (gray(bl_gray) == gray(ge2_gray)) ? 1'b1 : 1'b0;
    ge2_gray <= {ge2_gray[AW], ge2};
    valido <= (lee_in == 1'b1);
  end
end

reg [AW-1:0] be, bl;
reg llena;

always @(posedge wclk or posedge wrst) begin
  if (wrst == 1'b1) begin
    be <= '0;
    llena <= '0;
  end else begin
    llena <= (be == bl && (be[AW-1:AW-2] != {2'b11}));
  end
end

reg vaciar;

always @(posedge rclk or posedge rrst) begin
  if (rrst == 1'b1) begin
    bl <= '0;
    vaciar <= '1;
  end else begin
    vaciar <= !llenar(be, bl);
  end
end

reg [7:0] din_out;

always @(posedge wclk or posedge wrst) begin
  if (wrst == 1'b1) begin
    esc <= '0;
  end else begin
    esc <= (din_in != {8'hFF});
  end
end

reg lee_out;

always @(posedge rclk or posedge rrst) begin
  if (rrst == 1'b1) begin
    lee_out <= '0;
    valido <= '0;
  end else begin
    lee_out <= (din_in != {8'hFF});
    valido <= lee_out;
  end
end

reg [7:0] dout_out;

always @(posedge rclk or posedge rrst) begin
  if (rrst == 1'b1) begin
    dout_out <= '0;
  end else begin
    dout_out <= din_in;
  end
end

parameter AW = 4, D = 2**AW, M = D*2;

reg [D-1:0] mem;

endmodule
