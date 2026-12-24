-- Ejercicio 9 del capítulo 55: la misma entidad que cnn_rapida.v (conv2 con P_I = P_O = 2).
library ieee;
use ieee.std_logic_1164.all;

entity cnn_rapida is
  port (
    clk, rst, val_e, sof_e                  : in  std_logic;
    pix_e                                   : in  std_logic_vector(7 downto 0);
    c1_val, p1_val, c2_val, val_s, sof_s    : out std_logic;
    c1_pix, p1_pix                          : out std_logic_vector(31 downto 0);
    c2_pix, pix_s                           : out std_logic_vector(63 downto 0));
end entity;

architecture rtl of cnn_rapida is
  signal c1_sof, p1_sof, c2_sof, c1v, p1v, c2v : std_logic;
  signal c1p, p1p : std_logic_vector(31 downto 0);
  signal c2p : std_logic_vector(63 downto 0);
begin
  u_c1 : entity work.conv3x3
    generic map (ANCHO => 28, CI => 1, CO => 4, PI => 1, PO => 1, CAPA => 1)
    port map (clk => clk, rst => rst, val_e => val_e, sof_e => sof_e, pix_e => pix_e,
              val_s => c1v, sof_s => c1_sof, pix_s => c1p);
  u_p1 : entity work.maxpool2
    generic map (ANCHO => 26, C => 4)
    port map (clk => clk, rst => rst, val_e => c1v, sof_e => c1_sof, pix_e => c1p,
              val_s => p1v, sof_s => p1_sof, pix_s => p1p);
  u_c2 : entity work.conv3x3
    generic map (ANCHO => 13, CI => 4, CO => 8, PI => 2, PO => 2, CAPA => 2)
    port map (clk => clk, rst => rst, val_e => p1v, sof_e => p1_sof, pix_e => p1p,
              val_s => c2v, sof_s => c2_sof, pix_s => c2p);
  u_p2 : entity work.maxpool2
    generic map (ANCHO => 11, C => 8)
    port map (clk => clk, rst => rst, val_e => c2v, sof_e => c2_sof, pix_e => c2p,
              val_s => val_s, sof_s => sof_s, pix_s => pix_s);
  c1_val <= c1v; p1_val <= p1v; c2_val <= c2v;
  c1_pix <= c1p; p1_pix <= p1p; c2_pix <= c2p;
end architecture;
