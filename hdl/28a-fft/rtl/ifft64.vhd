-- Envoltorio para el banco: FFT de 64 puntos inversa.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ifft64 is
  port (clk, rst, ent_val  : in  std_logic;
        ent_re, ent_im     : in  signed(15 downto 0);
        sal_val, sal_ini   : out std_logic;
        sal_k              : out unsigned(5 downto 0);
        sal_re, sal_im     : out signed(15 downto 0));
end entity;

architecture rtl of ifft64 is
begin
  u : entity work.fft generic map (N => 64, W => 16, ESCALA => -1, INVERSA => 1)
    port map (clk => clk, rst => rst, ent_val => ent_val, ent_re => ent_re,
              ent_im => ent_im, sal_val => sal_val, sal_ini => sal_ini,
              sal_k => sal_k, sal_re => sal_re, sal_im => sal_im);
end architecture;
