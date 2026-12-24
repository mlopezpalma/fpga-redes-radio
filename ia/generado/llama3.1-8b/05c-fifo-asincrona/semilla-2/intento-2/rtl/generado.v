module fifo_asincrona #(
  parameter W = 8,
  parameter AW = 4
) (
  input  wire wclk,      // reloj del escritor
  input  wire wrst,     // reset del escritor
  output reg esc,       // solicitud de escritura
  output reg [W-1:0] din, // datos para escribir
  output reg llena,     // llena

  input  wire rclk,      // reloj del lector
  input  wire rrst,     // reset del lector
  output reg lee,       // solicitud de lectura
  output reg [W-1:0] dout, // datos para leer
  output reg valido,    // válido si se ha leído un dato
  output reg vacia       // vacía si no hay datos
);

reg [AW+1:0] be_gray, gl1_gray, gl2_gray;   // punteros de escritura en Gray
reg [AW+1:0] bl_gray, ge1_gray, ge2_gray;   // punteros de lectura en Gray

reg llena_prev, vacia_prev;

wire [AW-1:0] be_bin, gl1_bin, gl2_bin;
wire [AW-1:0] bl_bin, ge1_bin, ge2_bin;

reg [W-1:0] mem [0:D-1]; // memoria FIFO

always @(posedge wclk) begin
  if (!wrst) begin
    be_gray <= 'b0;
    gl1_gray <= 'b0;
    gl2_gray <= 'b0;
    llena <= 'b0;
  end else begin
    if (esc && !llena) begin
      mem[be_bin] <= din;
    end
    be_gray <= {be_gray[AW], (be_gray >> 1)};
    gl2_gray <= {gl2_gray[AW], (gl2_gray >> 1)};
    llena <= (be_gray == gl2_gray ^ (3 << (AW-1)));
    gl1_gray <= gl2_gray;
    be_gray <= (be_gray + (esc && !llena)) % D;
  end
end

always @(posedge rclk) begin
  if (!rrst) begin
    bl_gray <= 'b0;
    ge1_gray <= 'b0;
    ge2_gray <= 'b0;
    valido <= 'b0;
    vacia <= 'b1;
  end else begin
    if (lee && !vacia) begin
      dout <= mem[bl_bin];
    end
    bl_gray <= {bl_gray[AW], (bl_gray >> 1)};
    ge2_gray <= {ge2_gray[AW], (ge2_gray >> 1)};
    vacia <= (bl_gray == ge2_gray);
    ge1_gray <= ge2_gray;
    bl_gray <= (bl_gray + (lee && !vacia)) % D;
    valido <= (lee && !vacia);
  end
end

always_comb begin
  be_bin = {be_gray[AW], (be_gray >> 1)};
  gl2_bin = {gl2_gray[AW], (gl2_gray >> 1)};

  if (be_gray == gl2_gray ^ (3 << (AW-1))) begin
    llena <= 'b1;
  end else begin
    llena <= 'b0;
  end

  ge_bin = {ge_gray[AW], (ge_gray >> 1)};
  bl_bin = {bl_gray[AW], (bl_gray >> 1)};

  if (bl_gray == ge2_gray) begin
    vacia <= 'b1;
  end else begin
    vacia <= 'b0;
  end

  valido <= (lee && !vacia);
end

reg [AW+1:0] ge_gray;

always @(posedge wclk) begin
  if (!wrst) begin
    ge_gray <= 'b0;
    gl2_gray <= 'b0;
  end else begin
    ge_gray <= {ge_gray[AW], (ge_gray >> 1)};
    gl2_gray <= {gl2_gray[AW], (gl2_gray >> 1)};
  end
end

always @(posedge rclk) begin
  if (!rrst) begin
    bl_gray <= 'b0;
    ge2_gray <= 'b0;
  end else begin
    bl_gray <= {bl_gray[AW], (bl_gray >> 1)};
    ge2_gray <= {ge2_gray[AW], (ge2_gray >> 1)};
  end
end

always_comb begin
  be_bin = {be_gray[AW], (be_gray >> 1)};
  gl2_bin = {gl2_gray[AW], (gl2_gray >> 1)};

  if (be_gray == gl2_gray ^ (3 << (AW-1))) begin
    llena <= 'b1;
  end else begin
    llena <= 'b0;
  end

  ge_bin = {ge_gray[AW], (ge_gray >> 1)};
  bl_bin = {bl_gray[AW], (bl_gray >> 1)};

  if (bl_gray == ge2_gray) begin
    vacia <= 'b1;
  end else begin
    vacia <= 'b0;
  end

  valido <= (lee && !vacia);
end

reg [W-1:0] mem [0:D-1]; // memoria FIFO

always @(posedge wclk) begin
  if (!wrst) begin
    be_gray <= 'b0;
    gl1_gray <= 'b0;
    gl2_gray <= 'b0;
  end else begin
    if (esc && !llena) begin
      mem[be_bin] <= din;
    end
    be_gray <= {be_gray[AW], (be_gray >> 1)};
    gl2_gray <= {gl2_gray[AW], (gl2_gray >> 1)};
    llena <= (be_gray == gl2_gray ^ (3 << (AW-1)));
    gl1_gray <= gl2_gray;
    be_gray <= (be_gray + (esc && !llena)) % D;
  end
end

always @(posedge rclk) begin
  if (!rrst) begin
    bl_gray <= 'b0;
    ge1_gray <= 'b0;
    ge2_gray <= 'b0;
    valido <= 'b0;
    vacia <= 'b1;
  end else begin
    if (lee && !vacia) begin
      dout <= mem[bl_bin];
    end
    bl_gray <= {bl_gray[AW], (bl_gray >> 1)};
    ge2_gray <= {ge2_gray[AW], (ge2_gray >> 1)};
    vacia <= (bl_gray == ge2_gray);
    ge1_gray <= ge2_gray;
    bl_gray <= (bl_gray + (lee && !vacia)) % D;
    valido <= (lee && !vacia);
  end
end

always_comb begin
  be_bin = {be_gray[AW], (be_gray >> 1)};
  gl2_bin = {gl2_gray[AW], (gl2_gray >> 1)};

  if (be_gray == gl2_gray ^ (3 << (AW-1))) begin
    llena <= 'b1;
  end else begin
    llena <= 'b0;
  end

  ge_bin = {ge_gray[AW], (ge_gray >> 1)};
  bl_bin = {bl_gray[AW], (bl_gray >> 1)};

  if (bl_gray == ge2_gray) begin
    vacia <= 'b1;
  end else begin
    vacia <= 'b0;
  end

  valido <= (lee && !vacia);
end

reg [AW+1:0] ge_gray;

always @(posedge wclk) begin
  if (!wrst) begin
    ge_gray <= 'b0;
    gl2_gray <= 'b0;
  end else begin
    ge_gray <= {ge_gray[AW], (ge_gray >> 1)};
    gl2_gray <= {gl2_gray[AW], (gl2_gray >> 1)};
  end
end

always @(posedge rclk) begin
  if (!rrst) begin
    bl_gray <= 'b0;
    ge2_gray <= 'b0;
  end else begin
    bl_gray <= {bl_gray[AW], (bl_gray >> 1)};
    ge2_gray <= {ge2_gray[AW], (ge2_gray >> 1)};
  end
end

always_comb begin
  be_bin = {be_gray[AW], (be_gray >> 1)};
  gl2_bin = {gl2_gray[AW], (gl2_gray >> 1)};

  if (be_gray == gl2_gray ^ (3 << (AW-1))) begin
    llena <= 'b1;
  end else begin
    llena <= 'b0;
  end

  ge_bin = {ge_gray[AW], (ge_gray >> 1)};
  bl_bin = {bl_gray[AW], (bl_gray >> 1)};

  if (bl_gray == ge2_gray) begin
    vacia <= 'b1;
  end else begin
    vacia <= 'b0;
  end

  valido <= (lee && !vacia);
end

endmodule
