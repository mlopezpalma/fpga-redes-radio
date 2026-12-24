-- Envoltorios con otros genéricos: el banco no pasa genéricos a GHDL,
-- así que cada variante es una entidad con sus valores por defecto.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.suma_ventana_pkg.all;

entity suma_ventana_cadena is
  generic (W : positive := 10; N : positive := 5; ARQ : natural := 0);
  port (clk, rst, ent_val : in std_logic; x : in signed(W-1 downto 0);
        sal_val : out std_logic; y : out signed(W + clog2(N) - 1 downto 0));
end entity;

architecture envoltorio of suma_ventana_cadena is
begin
  u : entity work.suma_ventana generic map (W, N, ARQ)
    port map (clk, rst, ent_val, x, sal_val, y);
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.suma_ventana_pkg.all;

entity suma_ventana_arbol is
  generic (W : positive := 8; N : positive := 13; ARQ : natural := 1);
  port (clk, rst, ent_val : in std_logic; x : in signed(W-1 downto 0);
        sal_val : out std_logic; y : out signed(W + clog2(N) - 1 downto 0));
end entity;

architecture envoltorio of suma_ventana_arbol is
begin
  u : entity work.suma_ventana generic map (W, N, ARQ)
    port map (clk, rst, ent_val, x, sal_val, y);
end architecture;
