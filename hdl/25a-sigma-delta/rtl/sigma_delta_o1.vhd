-- Envoltorio de prueba: el mismo modulador con ORDEN = 1.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sigma_delta_o1 is
  port (
    clk : in  std_logic;
    rst : in  std_logic;
    x   : in  signed(15 downto 0);
    y   : out std_logic
  );
end entity;

architecture rtl of sigma_delta_o1 is
begin
  u : entity work.sigma_delta
    generic map (W => 16, ORDEN => 1, G => 5)
    port map (clk => clk, rst => rst, x => x, y => y);
end architecture;
