// Generator : SpinalHDL v1.15.1    git head : 29acb00d94a438b959655fc7db981ac734c2d27c
// Component : ordenacion

`timescale 1ns/1ps

module ordenacion (
  input  wire          clk,
  input  wire          rst,
  input  wire          ent_val,
  input  wire [63:0]   ent,
  output wire          sal_val,
  output wire [63:0]   sal
);

  wire       [7:0]    _zz_sal;
  wire       [7:0]    _zz_sal_1;
  wire       [7:0]    _zz_sal_2;
  wire       [7:0]    _zz_sal_3;
  wire       [7:0]    _zz_sal_4;
  wire       [7:0]    _zz_sal_5;
  wire       [7:0]    _zz_sal_6;
  wire       [7:0]    _zz_sal_7;
  wire                _zz_sal_8;
  wire                _zz_sal_9;
  wire                _zz_sal_10;
  wire                _zz_sal_11;
  reg        [7:0]    _zz_sal_12;
  reg        [7:0]    _zz_sal_13;
  reg        [7:0]    _zz_sal_14;
  reg        [7:0]    _zz_sal_15;
  reg        [7:0]    _zz_sal_16;
  reg        [7:0]    _zz_sal_17;
  reg        [7:0]    _zz_sal_18;
  reg        [7:0]    _zz_sal_19;
  reg                 ent_val_regNext;
  wire                _zz_sal_20;
  wire                _zz_sal_21;
  wire                _zz_sal_22;
  wire                _zz_sal_23;
  reg        [7:0]    _zz_sal_24;
  reg        [7:0]    _zz_sal_25;
  reg        [7:0]    _zz_sal_26;
  reg        [7:0]    _zz_sal_27;
  reg        [7:0]    _zz_sal_28;
  reg        [7:0]    _zz_sal_29;
  reg        [7:0]    _zz_sal_30;
  reg        [7:0]    _zz_sal_31;
  reg                 ent_val_regNext_regNext;
  wire                _zz_sal_32;
  wire                _zz_sal_33;
  wire                _zz_sal_34;
  wire                _zz_sal_35;
  reg        [7:0]    _zz_sal_36;
  reg        [7:0]    _zz_sal_37;
  reg        [7:0]    _zz_sal_38;
  reg        [7:0]    _zz_sal_39;
  reg        [7:0]    _zz_sal_40;
  reg        [7:0]    _zz_sal_41;
  reg        [7:0]    _zz_sal_42;
  reg        [7:0]    _zz_sal_43;
  reg                 ent_val_regNext_regNext_regNext;
  wire                _zz_sal_44;
  wire                _zz_sal_45;
  reg        [7:0]    _zz_sal_46;
  reg        [7:0]    _zz_sal_47;
  reg        [7:0]    _zz_sal_48;
  reg        [7:0]    _zz_sal_49;
  reg        [7:0]    _zz_sal_50;
  reg        [7:0]    _zz_sal_51;
  reg        [7:0]    _zz_sal_52;
  reg        [7:0]    _zz_sal_53;
  reg                 ent_val_regNext_regNext_regNext_regNext;
  wire                _zz_sal_54;
  wire                _zz_sal_55;
  reg        [7:0]    _zz_sal_56;
  reg        [7:0]    _zz_sal_57;
  reg        [7:0]    _zz_sal_58;
  reg        [7:0]    _zz_sal_59;
  reg        [7:0]    _zz_sal_60;
  reg        [7:0]    _zz_sal_61;
  reg        [7:0]    _zz_sal_62;
  reg        [7:0]    _zz_sal_63;
  reg                 ent_val_regNext_regNext_regNext_regNext_regNext;
  wire                _zz_sal_64;
  wire                _zz_sal_65;
  wire                _zz_sal_66;
  reg        [7:0]    _zz_sal_67;
  reg        [7:0]    _zz_sal_68;
  reg        [7:0]    _zz_sal_69;
  reg        [7:0]    _zz_sal_70;
  reg        [7:0]    _zz_sal_71;
  reg        [7:0]    _zz_sal_72;
  reg        [7:0]    _zz_sal_73;
  reg        [7:0]    _zz_sal_74;
  reg                 ent_val_regNext_regNext_regNext_regNext_regNext_regNext;

  assign _zz_sal = ent[7 : 0];
  assign _zz_sal_1 = ent[15 : 8];
  assign _zz_sal_2 = ent[23 : 16];
  assign _zz_sal_3 = ent[31 : 24];
  assign _zz_sal_4 = ent[39 : 32];
  assign _zz_sal_5 = ent[47 : 40];
  assign _zz_sal_6 = ent[55 : 48];
  assign _zz_sal_7 = ent[63 : 56];
  assign _zz_sal_8 = (_zz_sal_1 < _zz_sal);
  assign _zz_sal_9 = (_zz_sal_3 < _zz_sal_2);
  assign _zz_sal_10 = (_zz_sal_5 < _zz_sal_4);
  assign _zz_sal_11 = (_zz_sal_7 < _zz_sal_6);
  assign _zz_sal_20 = (_zz_sal_14 < _zz_sal_12);
  assign _zz_sal_21 = (_zz_sal_15 < _zz_sal_13);
  assign _zz_sal_22 = (_zz_sal_18 < _zz_sal_16);
  assign _zz_sal_23 = (_zz_sal_19 < _zz_sal_17);
  assign _zz_sal_32 = (_zz_sal_26 < _zz_sal_25);
  assign _zz_sal_33 = (_zz_sal_30 < _zz_sal_29);
  assign _zz_sal_34 = (_zz_sal_28 < _zz_sal_24);
  assign _zz_sal_35 = (_zz_sal_31 < _zz_sal_27);
  assign _zz_sal_44 = (_zz_sal_42 < _zz_sal_38);
  assign _zz_sal_45 = (_zz_sal_41 < _zz_sal_37);
  assign _zz_sal_54 = (_zz_sal_50 < _zz_sal_48);
  assign _zz_sal_55 = (_zz_sal_51 < _zz_sal_49);
  assign _zz_sal_64 = (_zz_sal_58 < _zz_sal_57);
  assign _zz_sal_65 = (_zz_sal_60 < _zz_sal_59);
  assign _zz_sal_66 = (_zz_sal_62 < _zz_sal_61);
  assign sal = {_zz_sal_74,_zz_sal_73,_zz_sal_72,_zz_sal_71,_zz_sal_70,_zz_sal_69,_zz_sal_68,_zz_sal_67};
  assign sal_val = ent_val_regNext_regNext_regNext_regNext_regNext_regNext;
  always @(posedge clk) begin
    _zz_sal_12 <= (_zz_sal_8 ? _zz_sal_1 : _zz_sal);
    _zz_sal_13 <= (_zz_sal_8 ? _zz_sal : _zz_sal_1);
    _zz_sal_14 <= (_zz_sal_9 ? _zz_sal_3 : _zz_sal_2);
    _zz_sal_15 <= (_zz_sal_9 ? _zz_sal_2 : _zz_sal_3);
    _zz_sal_16 <= (_zz_sal_10 ? _zz_sal_5 : _zz_sal_4);
    _zz_sal_17 <= (_zz_sal_10 ? _zz_sal_4 : _zz_sal_5);
    _zz_sal_18 <= (_zz_sal_11 ? _zz_sal_7 : _zz_sal_6);
    _zz_sal_19 <= (_zz_sal_11 ? _zz_sal_6 : _zz_sal_7);
    _zz_sal_24 <= (_zz_sal_20 ? _zz_sal_14 : _zz_sal_12);
    _zz_sal_25 <= (_zz_sal_21 ? _zz_sal_15 : _zz_sal_13);
    _zz_sal_26 <= (_zz_sal_20 ? _zz_sal_12 : _zz_sal_14);
    _zz_sal_27 <= (_zz_sal_21 ? _zz_sal_13 : _zz_sal_15);
    _zz_sal_28 <= (_zz_sal_22 ? _zz_sal_18 : _zz_sal_16);
    _zz_sal_29 <= (_zz_sal_23 ? _zz_sal_19 : _zz_sal_17);
    _zz_sal_30 <= (_zz_sal_22 ? _zz_sal_16 : _zz_sal_18);
    _zz_sal_31 <= (_zz_sal_23 ? _zz_sal_17 : _zz_sal_19);
    _zz_sal_36 <= (_zz_sal_34 ? _zz_sal_28 : _zz_sal_24);
    _zz_sal_37 <= (_zz_sal_32 ? _zz_sal_26 : _zz_sal_25);
    _zz_sal_38 <= (_zz_sal_32 ? _zz_sal_25 : _zz_sal_26);
    _zz_sal_39 <= (_zz_sal_35 ? _zz_sal_31 : _zz_sal_27);
    _zz_sal_40 <= (_zz_sal_34 ? _zz_sal_24 : _zz_sal_28);
    _zz_sal_41 <= (_zz_sal_33 ? _zz_sal_30 : _zz_sal_29);
    _zz_sal_42 <= (_zz_sal_33 ? _zz_sal_29 : _zz_sal_30);
    _zz_sal_43 <= (_zz_sal_35 ? _zz_sal_27 : _zz_sal_31);
    _zz_sal_46 <= _zz_sal_36;
    _zz_sal_47 <= (_zz_sal_45 ? _zz_sal_41 : _zz_sal_37);
    _zz_sal_48 <= (_zz_sal_44 ? _zz_sal_42 : _zz_sal_38);
    _zz_sal_49 <= _zz_sal_39;
    _zz_sal_50 <= _zz_sal_40;
    _zz_sal_51 <= (_zz_sal_45 ? _zz_sal_37 : _zz_sal_41);
    _zz_sal_52 <= (_zz_sal_44 ? _zz_sal_38 : _zz_sal_42);
    _zz_sal_53 <= _zz_sal_43;
    _zz_sal_56 <= _zz_sal_46;
    _zz_sal_57 <= _zz_sal_47;
    _zz_sal_58 <= (_zz_sal_54 ? _zz_sal_50 : _zz_sal_48);
    _zz_sal_59 <= (_zz_sal_55 ? _zz_sal_51 : _zz_sal_49);
    _zz_sal_60 <= (_zz_sal_54 ? _zz_sal_48 : _zz_sal_50);
    _zz_sal_61 <= (_zz_sal_55 ? _zz_sal_49 : _zz_sal_51);
    _zz_sal_62 <= _zz_sal_52;
    _zz_sal_63 <= _zz_sal_53;
    _zz_sal_67 <= _zz_sal_56;
    _zz_sal_68 <= (_zz_sal_64 ? _zz_sal_58 : _zz_sal_57);
    _zz_sal_69 <= (_zz_sal_64 ? _zz_sal_57 : _zz_sal_58);
    _zz_sal_70 <= (_zz_sal_65 ? _zz_sal_60 : _zz_sal_59);
    _zz_sal_71 <= (_zz_sal_65 ? _zz_sal_59 : _zz_sal_60);
    _zz_sal_72 <= (_zz_sal_66 ? _zz_sal_62 : _zz_sal_61);
    _zz_sal_73 <= (_zz_sal_66 ? _zz_sal_61 : _zz_sal_62);
    _zz_sal_74 <= _zz_sal_63;
  end

  always @(posedge clk) begin
    if(rst) begin
      ent_val_regNext <= 1'b0;
      ent_val_regNext_regNext <= 1'b0;
      ent_val_regNext_regNext_regNext <= 1'b0;
      ent_val_regNext_regNext_regNext_regNext <= 1'b0;
      ent_val_regNext_regNext_regNext_regNext_regNext <= 1'b0;
      ent_val_regNext_regNext_regNext_regNext_regNext_regNext <= 1'b0;
    end else begin
      ent_val_regNext <= ent_val;
      ent_val_regNext_regNext <= ent_val_regNext;
      ent_val_regNext_regNext_regNext <= ent_val_regNext_regNext;
      ent_val_regNext_regNext_regNext_regNext <= ent_val_regNext_regNext_regNext;
      ent_val_regNext_regNext_regNext_regNext_regNext <= ent_val_regNext_regNext_regNext_regNext;
      ent_val_regNext_regNext_regNext_regNext_regNext_regNext <= ent_val_regNext_regNext_regNext_regNext_regNext;
    end
  end


endmodule
