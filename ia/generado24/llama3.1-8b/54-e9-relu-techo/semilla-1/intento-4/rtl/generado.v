module motor_techo(
  input clk,
  input rst,
  input cfg_we,
  input [11:0] cfg_dir,
  input [31:0] cfg_dato,
  output reg ent_val,
  output reg [8P-1:0] ent_dato,
  output logic listo,
  output logic val_sal,
  output [3:0] clase,
  output [WA-1:0] punt,
  output logic mem_pide,
  output [AM-1:0] mem_dir,
  output [7:0] mem_lon,
  output logic mem_acepta,
  output logic mem_val,
  output [8P-1:0] mem_dato
);

reg [31:0] techo;
reg [31:0] a;

always @(posedge clk) begin
  if (rst) begin
    ent_val <= 1'b0;
    ent_dato <= 32'd0;
    listo <= 1'b0;
    val_sal <= 1'b0;
    clase <= 4'd0;
    punt <= WA'd0;
    mem_pide <= 1'b0;
    mem_dir <= AM'd0;
    mem_lon <= 8'd0;
    mem_acepta <= 1'b0;
    mem_val <= 1'b0;
    mem_dato <= 32'd0;
  end else begin
    if (cfg_we) begin
      a <= cfg_dato;
      techo <= {24{cfg_dato[31]}};
    end

    ent_val <= 1'b1;
    listo <= 1'b1;

    case (cfg_dir)
      // primera capa
      12'd0: begin
        ent_dato <= a >> cfg_dato[7];
      end
      default: begin
        ent_dato <= {techo, a[31:24] >> cfg_dato[7]};
      end
    endcase

    val_sal <= 1'b1;
    clase <= {4{a[3]}};
    punt <= WA'd0;

    case (cfg_dir)
      // primera capa
      12'd0: begin
        mem_pide <= 1'b1;
        mem_dir <= cfg_dato[7:0];
        mem_lon <= cfg_dato[15:8];
      end
      default: begin
        mem_acepta <= 1'b1;
        mem_val <= 1'b1;
        mem_dato <= {techo, a[31:24]};
      end
    endcase

  end
end

always @(posedge clk) begin
  if (rst) begin
    punt <= WA'd0;
  end else begin
    case (cfg_dir)
      // primera capa
      12'h00: begin
        punt <= {punt[WA-2:0], cfg_dato[7]};
      end
      default: begin
        punt <= WA'd0;
      end
    endcase
  end
end

assign mem_lon = cfg_dato[15:8];

endmodule
