-- Envoltorio VHDL-2008 de la red 64-16-10 de hls4ml (rtl/hls/myproject.vhd).
-- Misma entidad y mismo comportamiento que mlp_hls4ml.v.
library ieee;
use ieee.std_logic_1164.all;

entity mlp_hls4ml is
    generic (BZ : natural := 17);                        -- bits de cada logit
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;                        -- síncrono, activo alto
        x        : in  std_logic_vector(319 downto 0);
        x_valido : in  std_logic;
        x_listo  : out std_logic;
        z        : out std_logic_vector(10*BZ-1 downto 0);
        z_valido : out std_logic
    );
end entity;

architecture envoltorio of mlp_hls4ml is
    signal v : std_logic_vector(9 downto 0);
    function s(k : natural) return natural is begin return k*BZ; end function;
begin
    red : entity work.myproject
        port map (
            ap_clk => clk, ap_rst => rst, ap_start => x_valido, ap_done => open,
            ap_idle => open, ap_ready => x_listo, x_ap_vld => x_valido, x => x,
            layer4_out_0 => z(s(1)-1 downto s(0)),  layer4_out_0_ap_vld => v(0),
            layer4_out_1 => z(s(2)-1 downto s(1)),  layer4_out_1_ap_vld => v(1),
            layer4_out_2 => z(s(3)-1 downto s(2)),  layer4_out_2_ap_vld => v(2),
            layer4_out_3 => z(s(4)-1 downto s(3)),  layer4_out_3_ap_vld => v(3),
            layer4_out_4 => z(s(5)-1 downto s(4)),  layer4_out_4_ap_vld => v(4),
            layer4_out_5 => z(s(6)-1 downto s(5)),  layer4_out_5_ap_vld => v(5),
            layer4_out_6 => z(s(7)-1 downto s(6)),  layer4_out_6_ap_vld => v(6),
            layer4_out_7 => z(s(8)-1 downto s(7)),  layer4_out_7_ap_vld => v(7),
            layer4_out_8 => z(s(9)-1 downto s(8)),  layer4_out_8_ap_vld => v(8),
            layer4_out_9 => z(s(10)-1 downto s(9)), layer4_out_9_ap_vld => v(9));
    z_valido <= v(0);
end architecture;
